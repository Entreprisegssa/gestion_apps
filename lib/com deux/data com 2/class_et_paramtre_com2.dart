import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_sorties.dart';
import 'dart:math';



/// Modèle pour les catégories de produits com2
class CategorieProduitcom2 {
  final String idCategorie;
  final String nomCategorie;
  final String? description;
  final IconData? icon;
  final String? iconName;
  final String? couleurHex;
  final bool isActif;
  final Timestamp dateCreation;
  final String? creePar;
  final int nombreProduits;

  CategorieProduitcom2({
    required this.idCategorie,
    required this.nomCategorie,
    this.description,
    this.icon,
    this.iconName,
    this.couleurHex,
    this.isActif = true,
    required this.dateCreation,
    this.creePar,
    this.nombreProduits = 0,
  });

  factory CategorieProduitcom2.fromMap(Map<String, dynamic> map) {
    return CategorieProduitcom2(
      idCategorie: map['idCategorie'] ?? '',
      nomCategorie: map['nomCategorie'] ?? '',
      description: map['description'],
      iconName: map['iconName'],
      couleurHex: map['couleurHex'],
      isActif: map['isActif'] ?? true,
      dateCreation: map['dateCreation'] ?? Timestamp.now(),
      creePar: map['creePar'],
      nombreProduits: map['nombreProduits'] ?? 0,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idCategorie': idCategorie,
      'nomCategorie': nomCategorie,
      'description': description,
      'iconName': iconName,
      'couleurHex': couleurHex,
      'isActif': isActif,
      'dateCreation': dateCreation,
      'creePar': creePar,
      'nombreProduits': nombreProduits,
    };
  }
}

/// Modèle pour les ajustements de stock com2 individuels
class AjustementStockcom2Individual {
  final String idAjustement;
  final String codeAjustement; // Code de 4 caractères
  final String idMagasin;
  final String nomMagasin;
  final String idProduit;
  final String nomProduit;
  final String unite;
  final num quantiteAvant;
  final num quantiteAjustee; // Quantité ajoutée ou retirée
  final num quantiteApres;
  final TypeAjustement typeAjustement; // ajout ou retrait
  final String motifAjustement; // Raison de l'ajustement
  final Timestamp dateAjustement;
  final String? ajustePar; // Nom de l'utilisateur
  final String? ajusteParId; // ID de l'utilisateur
  final String? commentaire;
  final Timestamp dateCreation;
  final bool isActif;

  AjustementStockcom2Individual({
    required this.idAjustement,
    required this.codeAjustement,
    required this.idMagasin,
    required this.nomMagasin,
    required this.idProduit,
    required this.nomProduit,
    required this.unite,
    required this.quantiteAvant,
    required this.quantiteAjustee,
    required this.quantiteApres,
    required this.typeAjustement,
    required this.motifAjustement,
    required this.dateAjustement,
    this.ajustePar,
    this.ajusteParId,
    this.commentaire,
    required this.dateCreation,
    this.isActif = true,
  });

  // Méthode pour obtenir le nom de la collection de stock spécifique au magasin
  String get collectionStockMagasin => 'produits_stock';

  /// Génère un code de 4 caractères aléatoire pour l'ajustement
  static String genererCodeAjustement() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random random = Random();
    return String.fromCharCodes(Iterable.generate(
        4, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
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
    return quantiteAjustee > 0 &&
        motifAjustement.isNotEmpty &&
        quantiteApres >= 0;
  }

  /// Retourne l'icône correspondant au type d'ajustement
  IconData get iconeAjustement {
    switch (typeAjustement) {
      case TypeAjustement.ajout:
        return Icons.add_circle_outline;
      case TypeAjustement.retrait:
        return Icons.remove_circle_outline;
    }
  }

  /// Retourne la couleur correspondant au type d'ajustement
  Color get couleurAjustement {
    switch (typeAjustement) {
      case TypeAjustement.ajout:
        return Colors.green;
      case TypeAjustement.retrait:
        return Colors.red;
    }
  }

  /// Retourne le libellé du type d'ajustement
  String get libelleAjustement {
    switch (typeAjustement) {
      case TypeAjustement.ajout:
        return 'AJOUT';
      case TypeAjustement.retrait:
        return 'RETRAIT';
    }
  }

  factory AjustementStockcom2Individual.fromMap(Map<String, dynamic> map) {
    return AjustementStockcom2Individual(
      idAjustement: map['idAjustement'] ?? '',
      codeAjustement: map['codeAjustement'] ?? '',
      idMagasin: map['idMagasin'] ?? '',
      nomMagasin: map['nomMagasin'] ?? '',
      idProduit: map['idProduit'] ?? '',
      nomProduit: map['nomProduit'] ?? '',
      unite: map['unite'] ?? 'Pièce',
      quantiteAvant: map['quantiteAvant'] ?? 0,
      quantiteAjustee: map['quantiteAjustee'] ?? 0,
      quantiteApres: map['quantiteApres'] ?? 0,
      typeAjustement: TypeAjustement.values.firstWhere(
        (e) =>
            e.toString().split('.').last == (map['typeAjustement'] ?? 'ajout'),
        orElse: () => TypeAjustement.ajout,
      ),
      motifAjustement: map['motifAjustement'] ?? '',
      dateAjustement: map['dateAjustement'] ?? Timestamp.now(),
      ajustePar: map['ajustePar'],
      ajusteParId: map['ajusteParId'],
      commentaire: map['commentaire'],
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
      'idProduit': idProduit,
      'nomProduit': nomProduit,
      'unite': unite,
      'quantiteAvant': quantiteAvant,
      'quantiteAjustee': quantiteAjustee,
      'quantiteApres': quantiteApres,
      'typeAjustement': typeAjustement.toString().split('.').last,
      'motifAjustement': motifAjustement,
      'dateAjustement': dateAjustement,
      'ajustePar': ajustePar,
      'ajusteParId': ajusteParId,
      'commentaire': commentaire,
      'dateCreation': dateCreation,
      'isActif': isActif,
    };
  }

  /// Crée un ajustement à partir des données du formulaire
  static AjustementStockcom2Individual creerAjustement({
    required String idMagasin,
    required String nomMagasin,
    required String idProduit,
    required String nomProduit,
    required String unite,
    required num quantiteAvant,
    required num quantiteAjustee,
    required TypeAjustement typeAjustement,
    required String motifAjustement,
    String? ajustePar,
    String? ajusteParId,
    String? commentaire,
  }) {
    final codeAjustement = genererCodeAjustement();
    final idAjustement = FirebaseFirestore.instance
        .collection('magasins_com2')
        .doc(idMagasin)
        .collection('ajustements')
        .doc()
        .id;

    final quantiteApres = calculerQuantiteApres(
      quantiteAvant: quantiteAvant,
      quantiteAjustee: quantiteAjustee,
      typeAjustement: typeAjustement,
    );

    return AjustementStockcom2Individual(
      idAjustement: idAjustement,
      codeAjustement: codeAjustement,
      idMagasin: idMagasin,
      nomMagasin: nomMagasin,
      idProduit: idProduit,
      nomProduit: nomProduit,
      unite: unite,
      quantiteAvant: quantiteAvant,
      quantiteAjustee: quantiteAjustee,
      quantiteApres: quantiteApres,
      typeAjustement: typeAjustement,
      motifAjustement: motifAjustement,
      dateAjustement: Timestamp.now(),
      ajustePar: ajustePar,
      ajusteParId: ajusteParId,
      commentaire: commentaire,
      dateCreation: Timestamp.now(),
      isActif: true,
    );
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

/// Classe ENTRÉE STOCK com2 - avec gestion par magasin uniquement
class EntreeStockcom2 {
  final String idEntree;
  final String codeEntree;
  
  // Informations magasin uniquement
  final String idMagasin;
  final String nomMagasin;

  final String? numeroFacture;
  final String? fournisseur;
  final String? commentaire;
  final Timestamp dateEntree;
  final String? saisiePar;
  final String? saisieParId;
  final List<Map<String, dynamic>> produits;
  final int nombreProduits;
  final num quantiteTotale;
  final Timestamp dateCreation;
  final String typeEntree;
  final bool? hasAdjustments;

  EntreeStockcom2({
    required this.idEntree,
    required this.codeEntree,
    required this.idMagasin,
    required this.nomMagasin,
    this.numeroFacture,
    this.fournisseur,
    this.commentaire,
    required this.dateEntree,
    this.saisiePar,
    this.saisieParId,
    required this.produits,
    required this.nombreProduits,
    required this.quantiteTotale,
    required this.dateCreation,
    this.typeEntree = 'achat',
    this.hasAdjustments,
  });

  // Méthode pour obtenir le nom de la collection de stock spécifique au magasin
  String get collectionStockMagasin => 'produits_stock';

  /// Génère un code de 4 caractères aléatoire
  static String genererCodeEntree() {
    const String chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789';
    Random random = Random();
    return String.fromCharCodes(Iterable.generate(
        4, (_) => chars.codeUnitAt(random.nextInt(chars.length))));
  }

  /// Crée une Map pour un produit de l'entrée
  static Map<String, dynamic> creerMapProduit({
    required String idProduit,
    required String nomProduit,
    required num quantite,
    required String unite,
    String? marque,
    String? modele,
    String? categorieNom,
    String? imageUrl,
    String? description,
    num quantiteAvant = 0,
    num? quantiteApres,
  }) {
    return {
      'idProduit': idProduit,
      'nomProduit': nomProduit,
      'quantite': quantite,
      'unite': unite,
      'marque': marque,
      'modele': modele,
      'categorieNom': categorieNom,
      'imageUrl': imageUrl,
      'description': description,
      'quantiteAvant': quantiteAvant,
      'quantiteApres': quantiteApres ?? (quantiteAvant + quantite),
      'dateAjout': Timestamp.now(),
    };
  }

  factory EntreeStockcom2.fromMap(Map<String, dynamic> map) {
    return EntreeStockcom2(
      idEntree: map['idEntree'] ?? '',
      codeEntree: map['codeEntree'] ?? '',
      idMagasin: map['idMagasin'] ?? '',
      nomMagasin: map['nomMagasin'] ?? '',
      numeroFacture: map['numeroFacture'],
      fournisseur: map['fournisseur'],
      commentaire: map['commentaire'],
      dateEntree: map['dateEntree'] ?? Timestamp.now(),
      saisiePar: map['saisiePar'],
      saisieParId: map['saisieParId'],
      produits: List<Map<String, dynamic>>.from(map['produits'] ?? []),
      nombreProduits: map['nombreProduits'] ?? 0,
      quantiteTotale: map['quantiteTotale'] ?? 0,
      dateCreation: map['dateCreation'] ?? Timestamp.now(),
      typeEntree: map['typeEntree'] ?? 'achat',
      hasAdjustments: map['hasAdjustments'] as bool?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idEntree': idEntree,
      'codeEntree': codeEntree,
      'idMagasin': idMagasin,
      'nomMagasin': nomMagasin,
      'numeroFacture': numeroFacture,
      'fournisseur': fournisseur,
      'commentaire': commentaire,
      'dateEntree': dateEntree,
      'saisiePar': saisiePar,
      'saisieParId': saisieParId,
      'produits': produits,
      'nombreProduits': nombreProduits,
      'quantiteTotale': quantiteTotale,
      'dateCreation': dateCreation,
      'typeEntree': typeEntree,
    };
  }

  /// Calcule le total des quantités de tous les produits
  num calculerQuantiteTotale() {
    return produits.fold(
        0, (total, produit) => total + (produit['quantite'] ?? 0));
  }

  /// Retourne la liste des noms de produits
  List<String> get nomsProduits {
    return produits.map((p) => p['nomProduit'] as String).toList();
  }

  /// Retourne un produit spécifique par son ID
  Map<String, dynamic>? getProduitById(String idProduit) {
    try {
      return produits.firstWhere((p) => p['idProduit'] == idProduit);
    } catch (e) {
      return null;
    }
  }
}

/// Modèle pour compatibilité - Entrée produit com2
class EntreeProduitcom2 {
  final String idEntree;
  final String idProduit;
  final String nomProduit;
  final String idMagasin;
  final String nomMagasin;
  final num quantite;
  final String unite;
  final String? fournisseur;
  final String? numeroFacture;
  final String? numeroLot;
  final DateTime? datePeremption;
  final Timestamp dateEntree;
  final String? saisiePar;
  final String? saisieParId;
  final String? commentaire;
  final String? typeEntree;

  EntreeProduitcom2({
    required this.idEntree,
    required this.idProduit,
    required this.nomProduit,
    required this.idMagasin,
    required this.nomMagasin,
    required this.quantite,
    required this.unite,
    this.fournisseur,
    this.numeroFacture,
    this.numeroLot,
    this.datePeremption,
    required this.dateEntree,
    this.saisiePar,
    this.saisieParId,
    this.commentaire,
    this.typeEntree = 'achat',
  });

  factory EntreeProduitcom2.fromMap(Map<String, dynamic> map) {
    return EntreeProduitcom2(
      idEntree: map['idEntree'] ?? '',
      idProduit: map['idProduit'] ?? '',
      nomProduit: map['nomProduit'] ?? '',
      idMagasin: map['idMagasin'] ?? '',
      nomMagasin: map['nomMagasin'] ?? '',
      quantite: map['quantite'] ?? 0,
      unite: map['unite'] ?? 'Pièce',
      fournisseur: map['fournisseur'],
      numeroFacture: map['numeroFacture'],
      numeroLot: map['numeroLot'],
      datePeremption: map['datePeremption'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['datePeremption'])
          : null,
      dateEntree: map['dateEntree'] ?? Timestamp.now(),
      saisiePar: map['saisiePar'],
      saisieParId: map['saisieParId'],
      commentaire: map['commentaire'],
      typeEntree: map['typeEntree'] ?? 'achat',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idEntree': idEntree,
      'idProduit': idProduit,
      'nomProduit': nomProduit,
      'idMagasin': idMagasin,
      'nomMagasin': nomMagasin,
      'quantite': quantite,
      'unite': unite,
      'fournisseur': fournisseur,
      'numeroFacture': numeroFacture,
      'numeroLot': numeroLot,
      'datePeremption': datePeremption?.millisecondsSinceEpoch,
      'dateEntree': dateEntree,
      'saisiePar': saisiePar,
      'saisieParId': saisieParId,
      'commentaire': commentaire,
      'typeEntree': typeEntree,
    };
  }
}

/// Modèle pour le stock d'un produit dans un magasin
class StockProduitMagasin {
  final String idProduit;
  final String idMagasin;
  final String nomMagasin;
  final num quantiteEnStock;
  final num? quantiteCritique;
  final num? quantiteReservee;
  final Timestamp derniereMiseAJour;
  final List<EntreeProduitcom2> dernieresEntrees;
  final List<SortieStockcom2> dernieresSorties;

  StockProduitMagasin({
    required this.idProduit,
    required this.idMagasin,
    required this.nomMagasin,
    required this.quantiteEnStock,
    this.quantiteCritique,
    this.quantiteReservee,
    required this.derniereMiseAJour,
    this.dernieresEntrees = const [],
    this.dernieresSorties = const [],
  });

  num get stockDisponible => quantiteEnStock - (quantiteReservee ?? 0);
  bool get estCritique =>
      quantiteCritique != null && quantiteEnStock <= quantiteCritique!;

  factory StockProduitMagasin.fromMap(Map<String, dynamic> map) {
    return StockProduitMagasin(
      idProduit: map['idProduit'] ?? '',
      idMagasin: map['idMagasin'] ?? '',
      nomMagasin: map['nomMagasin'] ?? '',
      quantiteEnStock: map['quantiteEnStock'] ?? 0,
      quantiteCritique: map['quantiteCritique'],
      quantiteReservee: map['quantiteReservee'],
      derniereMiseAJour: map['derniereMiseAJour'] ?? Timestamp.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idProduit': idProduit,
      'idMagasin': idMagasin,
      'nomMagasin': nomMagasin,
      'quantiteEnStock': quantiteEnStock,
      'quantiteCritique': quantiteCritique,
      'quantiteReservee': quantiteReservee,
      'derniereMiseAJour': derniereMiseAJour,
    };
  }
}