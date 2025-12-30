import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20deux/data%20com%202/class_et_paramtre_com2.dart';


/// Modèle pour les produits com2
class Produitcom2 {
  final String idProduit;
  final String nomProduit;
  final String? description;
  final String? imageUrl;
  final String? unite;
  final CategorieProduitcom2? categorie;
  final String? categorieId;
  final String? categorieNom;
  final String? marque;
  final String? modele;
  final String? codeBarre;
  final String? reference;
  final String? commentaires;
  final bool isActif;
  final Timestamp dateCreation;
  final Timestamp? lastModified;
  final String? creePar;
  final List<String> magasinsQuiPossedent; // IDs des magasins au lieu des entreprises
  final int nombreMagasins; // Calculé depuis la liste ci-dessus
  final Map<String, dynamic>? metadonnees; // Données supplémentaires flexibles

  Produitcom2({
    required this.idProduit,
    required this.nomProduit,
    this.description,
    this.imageUrl,
    this.unite,
    this.categorie,
    this.categorieId,
    this.categorieNom,
    this.marque,
    this.modele,
    this.codeBarre,
    this.reference,
    this.commentaires,
    this.isActif = true,
    required this.dateCreation,
    this.lastModified,
    this.creePar,
    this.magasinsQuiPossedent = const [],
    this.metadonnees,
  }) : nombreMagasins = magasinsQuiPossedent.length;

  factory Produitcom2.fromMap(Map<String, dynamic> map) {
    return Produitcom2(
      idProduit: map['idProduit'] ?? '',
      nomProduit: map['nomProduit'] ?? '',
      description: map['description'],
      imageUrl: map['imageUrl'],
      unite: map['unite'],
      categorieId: map['categorieId'],
      categorieNom: map['categorieNom'],
      marque: map['marque'],
      modele: map['modele'],
      codeBarre: map['codeBarre'],
      reference: map['reference'],
      commentaires: map['commentaires'],
      isActif: map['isActif'] ?? true,
      dateCreation: map['dateCreation'] ?? Timestamp.now(),
      lastModified: map['lastModified'],
      creePar: map['creePar'],
      magasinsQuiPossedent: List<String>.from(map['magasinsQuiPossedent'] ?? []),
      metadonnees: map['metadonnees'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idProduit': idProduit,
      'nomProduit': nomProduit,
      'description': description,
      'imageUrl': imageUrl,
      'unite': unite,
      'categorieId': categorieId,
      'categorieNom': categorieNom,
      'marque': marque,
      'modele': modele,
      'codeBarre': codeBarre,
      'reference': reference,
      'commentaires': commentaires,
      'isActif': isActif,
      'dateCreation': dateCreation,
      'lastModified': lastModified,
      'creePar': creePar,
      'magasinsQuiPossedent': magasinsQuiPossedent,
      'nombreMagasins': nombreMagasins,
      'metadonnees': metadonnees,
    };
  }

  /// Créer une copie avec des modifications
  Produitcom2 copyWith({
    String? idProduit,
    String? nomProduit,
    String? description,
    String? imageUrl,
    String? unite,
    CategorieProduitcom2? categorie,
    String? categorieId,
    String? categorieNom,
    String? marque,
    String? modele,
    String? codeBarre,
    String? reference,
    String? commentaires,
    bool? isActif,
    Timestamp? dateCreation,
    Timestamp? lastModified,
    String? creePar,
    List<String>? magasinsQuiPossedent,
    Map<String, dynamic>? metadonnees,
  }) {
    return Produitcom2(
      idProduit: idProduit ?? this.idProduit,
      nomProduit: nomProduit ?? this.nomProduit,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      unite: unite ?? this.unite,
      categorie: categorie ?? this.categorie,
      categorieId: categorieId ?? this.categorieId,
      categorieNom: categorieNom ?? this.categorieNom,
      marque: marque ?? this.marque,
      modele: modele ?? this.modele,
      codeBarre: codeBarre ?? this.codeBarre,
      reference: reference ?? this.reference,
      commentaires: commentaires ?? this.commentaires,
      isActif: isActif ?? this.isActif,
      dateCreation: dateCreation ?? this.dateCreation,
      lastModified: lastModified ?? this.lastModified,
      creePar: creePar ?? this.creePar,
      magasinsQuiPossedent: magasinsQuiPossedent ?? this.magasinsQuiPossedent,
      metadonnees: metadonnees ?? this.metadonnees,
    );
  }

  /// Ajouter un magasin à la liste
  Produitcom2 ajouterMagasin(String magasinId) {
    if (magasinsQuiPossedent.contains(magasinId)) {
      return this; // Déjà présent
    }
    
    final nouvelleList = List<String>.from(magasinsQuiPossedent)
      ..add(magasinId);
    
    return copyWith(
      magasinsQuiPossedent: nouvelleList,
      lastModified: Timestamp.now(),
    );
  }

  /// Retirer un magasin de la liste
  Produitcom2 retirerMagasin(String magasinId) {
    final nouvelleList = List<String>.from(magasinsQuiPossedent)
      ..remove(magasinId);
    
    return copyWith(
      magasinsQuiPossedent: nouvelleList,
      lastModified: Timestamp.now(),
    );
  }

  /// Vérifier si un magasin possède ce produit
  bool estPossedePar(String magasinId) {
    return magasinsQuiPossedent.contains(magasinId);
  }

  /// Obtenir la description formatée
  String get descriptionFormatee {
    if (description == null || description!.isEmpty) {
      return 'Aucune description disponible';
    }
    return description!;
  }

  /// Obtenir le nom complet (avec marque et modèle si disponibles)
  String get nomComplet {
    final List<String> parties = [nomProduit];
    
    if (marque != null && marque!.isNotEmpty) {
      parties.insert(0, marque!);
    }
    
    if (modele != null && modele!.isNotEmpty) {
      parties.add('($modele)');
    }
    
    return parties.join(' ');
  }

  /// Obtenir les informations techniques formatées
  Map<String, String> get informationsTechniques {
    final Map<String, String> infos = {};
    
    if (marque != null && marque!.isNotEmpty) {
      infos['Marque'] = marque!;
    }
    
    if (modele != null && modele!.isNotEmpty) {
      infos['Modèle'] = modele!;
    }
    
    if (reference != null && reference!.isNotEmpty) {
      infos['Référence'] = reference!;
    }
    
    if (codeBarre != null && codeBarre!.isNotEmpty) {
      infos['Code-barres'] = codeBarre!;
    }
    
    if (unite != null && unite!.isNotEmpty) {
      infos['Unité'] = unite!;
    }
    
    return infos;
  }

  /// Vérifier si le produit a une image
  bool get aUneImage {
    return imageUrl != null && imageUrl!.isNotEmpty;
  }

  /// Vérifier si le produit est complet (a tous les champs obligatoires)
  bool get estComplet {
    return nomProduit.isNotEmpty && 
           categorieId != null && 
           categorieId!.isNotEmpty;
  }

  /// Obtenir le statut formaté
  String get statutFormatte {
    return isActif ? 'Actif' : 'Inactif';
  }

  /// Obtenir la date de création formatée
  String get dateCreationFormatee {
    return '${dateCreation.toDate().day.toString().padLeft(2, '0')}/'
           '${dateCreation.toDate().month.toString().padLeft(2, '0')}/'
           '${dateCreation.toDate().year}';
  }

  /// Obtenir la date de dernière modification formatée
  String get lastModifiedFormatee {
    if (lastModified == null) return 'Non modifié';
    
    return '${lastModified!.toDate().day.toString().padLeft(2, '0')}/'
           '${lastModified!.toDate().month.toString().padLeft(2, '0')}/'
           '${lastModified!.toDate().year}';
  }

  /// Obtenir la liste formatée des magasins
  String get magasinsFormattes {
    if (magasinsQuiPossedent.isEmpty) {
      return 'Aucun magasin';
    }
    
    if (magasinsQuiPossedent.length == 1) {
      return '1 magasin';
    }
    
    return '${magasinsQuiPossedent.length} magasins';
  }

  /// Vérifier si le produit est disponible dans plusieurs magasins
  bool get estMultiMagasin {
    return magasinsQuiPossedent.length > 1;
  }

  /// Obtenir les statistiques du produit
  Map<String, dynamic> get statistiques {
    return {
      'id': idProduit,
      'nom': nomComplet,
      'categorie': categorieNom ?? 'Sans catégorie',
      'nombreMagasins': nombreMagasins,
      'estActif': isActif,
      'estComplet': estComplet,
      'aUneImage': aUneImage,
      'estMultiMagasin': estMultiMagasin,
      'dateCreation': dateCreation.toDate(),
      'lastModified': lastModified?.toDate(),
    };
  }

  @override
  String toString() {
    return 'Produitcom2(id: $idProduit, nom: $nomProduit, categorie: $categorieNom, magasins: $nombreMagasins, actif: $isActif)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is Produitcom2 &&
           other.idProduit == idProduit &&
           other.nomProduit == nomProduit &&
           other.categorieId == categorieId;
  }

  @override
  int get hashCode {
    return idProduit.hashCode ^ 
           nomProduit.hashCode ^ 
           categorieId.hashCode;
  }
}