import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';

/// Modèle pour les produits Yedie
class ProduitYedie {
  final String idProduit;
  final String nomProduit;
  final String? description;
  final String? imageUrl;
  final String? unite;
  final CategorieProduitYedie? categorie;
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
  final List<String> entreprisesQuiPossedent; // IDs des entreprises
  final int nombreEntreprises; // Calculé depuis la liste ci-dessus
  final Map<String, dynamic>? metadonnees; // Données supplémentaires flexibles

  ProduitYedie({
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
    this.entreprisesQuiPossedent = const [],
    this.metadonnees,
  }) : nombreEntreprises = entreprisesQuiPossedent.length;

  factory ProduitYedie.fromMap(Map<String, dynamic> map) {
    return ProduitYedie(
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
      entreprisesQuiPossedent: List<String>.from(map['entreprisesQuiPossedent'] ?? []),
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
      'entreprisesQuiPossedent': entreprisesQuiPossedent,
      'nombreEntreprises': nombreEntreprises,
      'metadonnees': metadonnees,
    };
  }

  /// Créer une copie avec des modifications
  ProduitYedie copyWith({
    String? idProduit,
    String? nomProduit,
    String? description,
    String? imageUrl,
    String? unite,
    CategorieProduitYedie? categorie,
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
    List<String>? entreprisesQuiPossedent,
    Map<String, dynamic>? metadonnees,
  }) {
    return ProduitYedie(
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
      entreprisesQuiPossedent: entreprisesQuiPossedent ?? this.entreprisesQuiPossedent,
      metadonnees: metadonnees ?? this.metadonnees,
    );
  }

  /// Ajouter une entreprise à la liste
  ProduitYedie ajouterEntreprise(String entrepriseId) {
    if (entreprisesQuiPossedent.contains(entrepriseId)) {
      return this; // Déjà présente
    }
    
    final nouvelleList = List<String>.from(entreprisesQuiPossedent)
      ..add(entrepriseId);
    
    return copyWith(
      entreprisesQuiPossedent: nouvelleList,
      lastModified: Timestamp.now(),
    );
  }

  /// Retirer une entreprise de la liste
  ProduitYedie retirerEntreprise(String entrepriseId) {
    final nouvelleList = List<String>.from(entreprisesQuiPossedent)
      ..remove(entrepriseId);
    
    return copyWith(
      entreprisesQuiPossedent: nouvelleList,
      lastModified: Timestamp.now(),
    );
  }

  /// Vérifier si une entreprise possède ce produit
  bool estPossedePar(String entrepriseId) {
    return entreprisesQuiPossedent.contains(entrepriseId);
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

  @override
  String toString() {
    return 'ProduitYedie(id: $idProduit, nom: $nomProduit, categorie: $categorieNom, actif: $isActif)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    
    return other is ProduitYedie &&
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