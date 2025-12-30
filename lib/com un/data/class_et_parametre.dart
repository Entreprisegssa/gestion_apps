import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/src/widgets/icon_data.dart';

class UserRoles {
  final String idUtilisateur;
  final String nomUtilisateur;
  final List<String> roles;

  UserRoles({
    required this.idUtilisateur,
    required this.nomUtilisateur,
    required this.roles,
  });
}

// class prix unitaire

/// Modèle pour un prix de produit à un moment donné
class PrixDeVenteProduit {
  final double prixVente;
  final Timestamp dateCreation;
  final String? creePar;
  final String? note;
  final String? creerParId;
  final Timestamp?
  dateEntreEnVigueur; // Ajouté pour la date d'entrée en vigueur

  PrixDeVenteProduit({
    required this.prixVente,
    required this.dateCreation,
    this.creePar,
    this.note,
    this.creerParId,
    this.dateEntreEnVigueur,
  });
}

/// Modèle pour un prix de produit à un moment donné
class PrixDeAchatProduit {
  final double prixAchat;
  final Timestamp dateCreation;
  final String? creePar;
  final String? note;
  final String? creerParId;
  final String? fournisseurId;

  PrixDeAchatProduit({
    required this.prixAchat,
    required this.dateCreation,
    this.creePar,
    this.note,
    this.creerParId,
    this.fournisseurId,
  });
}

class IconModel {
  final String nom;
  final IconData icone;
  final String categorie;

  IconModel({required this.nom, required this.icone, required this.categorie});
}

class CategorieProduit {
  final String idCategorie;
  final String nomCategorie;
  final Timestamp date;
  final IconData? icon; // Changé de IconModel? à IconData?
  final String?
  iconName; // Ajout du nom de l'icône pour faciliter le stockage Firebase
  final bool isActif; // Ajout de cette propriété

  CategorieProduit({
    required this.idCategorie,
    required this.nomCategorie,
    required this.date,
    this.icon,
    this.iconName,
    this.isActif = true, // Valeur par défaut à true
  });
}

// model produit
class ModelPorduitEcranDeLecranDeGestion {
  String? id;
  final String nomProduit;
  final num qteCritique;
  final String unites;
  num? qteEnStock;
  final List<CategorieProduit> categorieproduit;
  final Timestamp date;
  final String? reference; // Ajouté pour la référence
  final bool isActif; // Nouvelle propriété

  final String imageProduit;
  List<PrixDeVenteProduit>?
  historiquePrixDeVente; // Ajouté pour l'historique des prix
  List<PrixDeAchatProduit>?
  historiquePrixDachat; // Ajouté pour l'historique des prix

  ModelPorduitEcranDeLecranDeGestion({
    required this.nomProduit,
    required this.qteCritique,
    required this.unites,
    required this.categorieproduit,
    required this.imageProduit,
    required this.date,
    this.reference,
    this.historiquePrixDeVente,
    this.historiquePrixDachat,
    this.qteEnStock,
    this.isActif = true,
    this.id,
  });
}

class User {
  final String idUtilisateur;
  String nomUtilisateur;
  String telephone;
  String photoUrl;
  bool estEnLigne;
  bool estInterne;
  String ville;
  List<String> rolesInternes;
  List<String> rolesExternes;
  List<String> rolesSuperUsers;
  List<Magasin> magasin;
  String password;
  final Timestamp date;
  final String? magasinId;
  final String? userType;

  User({
    required this.idUtilisateur,
    required this.nomUtilisateur,
    required this.telephone,
    required this.photoUrl,
    required this.estEnLigne,
    required this.estInterne,
    required this.ville,
    required this.rolesInternes,
    required this.rolesExternes,
    required this.rolesSuperUsers,
    this.magasin = const [],
    required this.password,
    required this.date,
    this.userType,
    this.magasinId, // Nouveau champ
  });
}

class Fournisseur {
  final String idFournisseur;
  final String nomFournisseur;
  final String photoUrl;
  final String contact;
  final String pays;
  final bool isActive;
  Fournisseur({
    required this.nomFournisseur,
    required this.photoUrl,
    required this.idFournisseur,
    required this.contact,
    required this.pays,
    required this.isActive,
  });
}

class ProduitCentreDeContole {
  final String idProduit;
  final String nomProduit;
  final String categorie;
  final String unite;
  final bool isActif;
  final num qte;
  final num prixAchat;
  final num prixVente;

  ProduitCentreDeContole({
    required this.idProduit,
    required this.nomProduit,
    required this.categorie,
    required this.isActif,
    required this.prixAchat,
    required this.prixVente,
    required this.qte,
    required this.unite,
  });
}

class Magasin {
  final String id;
  final String nom;
  final String ville;
  final String type;
  int? nombreEmployes;
  List<String>? employers;
  String? photo;
  List<ProduitCentreDeContole> produitsgeresParLeMagasin; // Non nullable
  bool?
  setupComplete; // Nouvel attribut pour indiquer si la configuration est terminée

  Magasin({
    required this.id,
    required this.nom,
    required this.ville,
    this.type = 'sous magasin',
    this.nombreEmployes,
    this.employers,
    List<ProduitCentreDeContole>? produits,
    this.photo,
    this.setupComplete,
  }) : produitsgeresParLeMagasin =
           produits ?? []; // Utiliser la liste fournie ou une liste vide
}

// Définition de la classe Role
class Role {
  final String id;
  final String nom;
  final String categorie; // 'interne', 'externe', ou 'mixte'

  Role({required this.id, required this.nom, required this.categorie});
}

class ModelProduitBon {
  final String id;
  final String nom;
  final String unite;
  final num qte;
  final num prixAchat;

  ModelProduitBon({
    required this.id,
    required this.nom,
    required this.unite,
    required this.qte,
    required this.prixAchat,
  });
}

// Mise à jour de la classe EntreeEnStock pour inclure les nouveaux champs
class EntreeEnStock {
  final String? id;
  final String numBon;
  final String fournisseur;
  final String? fournisseurId; // Nouveau champ
  final Timestamp dateLivraison;
  final List<ModelProduitBon> produits;
  final String? magasinId; // Nouveau champ
  final String? userId; // Nouveau champ
  final Timestamp? dateCreation; // Nouveau champ

  EntreeEnStock({
    required this.numBon,
    required this.fournisseur,
    this.fournisseurId,
    required this.dateLivraison,
    required this.produits,
    this.magasinId,
    this.userId,
    this.dateCreation,
    this.id,
  });
}

//model produit transfert
class ModelProduitTransfert {
  final String idProduit;
  final String nomProduit;
  final String qte;
  final num prixVente;
  final num prixAchat;

  ModelProduitTransfert({
    required this.idProduit,
    required this.nomProduit,
    required this.prixAchat,
    required this.prixVente,
    required this.qte,
  });
}

class ModelProduitTransfertMagasin {
  final String idTransfert;
  final String idMagasin;
  final String nomMagasin;
  final Timestamp dateTransfert;
  final List<ModelProduitTransfert> produits;
  final String? utilisateurId; // ID de l'utilisateur qui a réalisé le transfert
  final String?
  utilisateurNom; // Nom de l'utilisateur qui a réalisé le transfert

  ModelProduitTransfertMagasin({
    required this.idTransfert,
    required this.idMagasin,
    required this.nomMagasin,
    required this.dateTransfert,
    required this.produits,
    this.utilisateurId,
    this.utilisateurNom,
  });

  // Factory method pour créer depuis un Map (si nécessaire)
  factory ModelProduitTransfertMagasin.fromMap(Map<String, dynamic> map) {
    return ModelProduitTransfertMagasin(
      idTransfert: map['id'] ?? '',
      idMagasin: map['magasinSourceId'] ?? '',
      nomMagasin: map['magasinSourceNom'] ?? '',
      dateTransfert: map['dateTransfert'] as Timestamp,
      produits: _extractProduits(map['produits'] ?? []),
      utilisateurId: map['utilisateurId'],
      utilisateurNom: map['utilisateurNom'],
    );
  }

  static List<ModelProduitTransfert> _extractProduits(
    List<dynamic> listeProduits,
  ) {
    return listeProduits.map((item) {
      return ModelProduitTransfert(
        idProduit: item['idProduit'] ?? '',
        nomProduit: item['produitNom'] ?? 'Produit inconnu',
        qte: (item['quantite'] ?? '0').toString(),
        prixAchat: (item['prixAchat'] as num?)?.toDouble() ?? 0.0,
        prixVente: (item['prixVente'] as num?)?.toDouble() ?? 0.0,
      );
    }).toList();
  }
}

//class ventes
class ModelProduitVentes {
  final String idProduit;
  final String nomProduit;
  final String unite;
  num qteProduit;
  num prixVente;
  num? prixAchat;
  num prixTotalProduit;

  ModelProduitVentes({
    required this.idProduit,
    required this.nomProduit,
    required this.unite,
    required this.qteProduit,
    required this.prixTotalProduit,
    this.prixAchat,
    required this.prixVente,
  });

  ModelProduitVentes copyWith({
    String? idProduit,
    String? nomProduit,
    num? qteProduit,
    num? prixVente,
    num? prixTotalProduit,
    String? unite,
  }) {
    return ModelProduitVentes(
      idProduit: idProduit ?? this.idProduit,
      nomProduit: nomProduit ?? this.nomProduit,
      qteProduit: qteProduit ?? this.qteProduit,
      prixVente: prixVente ?? this.prixVente,
      prixTotalProduit: prixTotalProduit ?? this.prixTotalProduit,
      unite: unite ?? this.unite,
    );
  }
}

class Ventes {
  final String idVente;
  final String idVendeur;
  final String idMagasin;
  final String nomVendeur;
  final DateTime date;
  final num totalVente;
  final num montantVerse;
  final num monnaie;
  final List<ModelProduitVentes> produits;
  String? nomMagasin;

  // Nouveaux champs pour le client
  final String? idClient;
  final String? nomClient;
  final String? contactClient;
  final bool avecClient; // Indique si la vente est associée à un client

  Ventes({
    required this.idVente,
    required this.totalVente,
    required this.date,
    required this.idMagasin,
    required this.idVendeur,
    required this.nomVendeur,
    required this.produits,
    required this.monnaie,
    required this.montantVerse,
    this.nomMagasin,
    this.idClient,
    this.nomClient,
    this.contactClient,
    this.avecClient = false,
  });

  // Méthode pour créer une copie de l'objet avec des valeurs potentiellement modifiées
  Ventes copyWith({
    String? idVente,
    String? idVendeur,
    String? idMagasin,
    String? nomVendeur,
    DateTime? date,
    num? totalVente,
    num? montantVerse,
    num? monnaie,
    List<ModelProduitVentes>? produits,
    String? nomMagasin,
    String? idClient,
    String? nomClient,
    String? contactClient,
    bool? avecClient,
  }) {
    return Ventes(
      idVente: idVente ?? this.idVente,
      idVendeur: idVendeur ?? this.idVendeur,
      idMagasin: idMagasin ?? this.idMagasin,
      nomVendeur: nomVendeur ?? this.nomVendeur,
      date: date ?? this.date,
      totalVente: totalVente ?? this.totalVente,
      montantVerse: montantVerse ?? this.montantVerse,
      monnaie: monnaie ?? this.monnaie,
      produits: produits ?? this.produits,
      nomMagasin: nomMagasin ?? this.nomMagasin,
      idClient: idClient ?? this.idClient,
      nomClient: nomClient ?? this.nomClient,
      contactClient: contactClient ?? this.contactClient,
      avecClient: avecClient ?? this.avecClient,
    );
  }

  // Méthode pour convertir en Map pour Firestore
  Map<String, dynamic> toMap() {
    return {
      'idVente': idVente,
      'idVendeur': idVendeur,
      'idMagasin': idMagasin,
      'nomVendeur': nomVendeur,
      'date': Timestamp.fromDate(date),
      'totalVente': totalVente,
      'montantVerse': montantVerse,
      'monnaie': monnaie,
      'nomMagasin': nomMagasin,
      'idClient': idClient,
      'nomClient': nomClient,
      'contactClient': contactClient,
      'avecClient': avecClient,
      'produits': produits
          .map(
            (p) => {
              'idProduit': p.idProduit,
              'nomProduit': p.nomProduit,
              'unite': p.unite,
              'qteProduit': p.qteProduit,
              'prixVente': p.prixVente,
              'prixAchat': p.prixAchat,
              'prixTotalProduit': p.prixTotalProduit,
            },
          )
          .toList(),
    };
  }

  // Méthode factory pour créer depuis Firestore
  factory Ventes.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

    return Ventes(
      idVente: doc.id,
      idVendeur: data['idVendeur'] ?? '',
      idMagasin: data['idMagasin'] ?? '',
      nomVendeur: data['nomVendeur'] ?? '',
      date: (data['date'] as Timestamp).toDate(),
      totalVente: data['totalVente'] ?? 0,
      montantVerse: data['montantVerse'] ?? 0,
      monnaie: data['monnaie'] ?? 0,
      nomMagasin: data['nomMagasin'],
      idClient: data['idClient'],
      nomClient: data['nomClient'],
      contactClient: data['contactClient'],
      avecClient: data['avecClient'] ?? false,
      produits:
          (data['produits'] as List<dynamic>?)
              ?.map(
                (p) => ModelProduitVentes(
                  idProduit: p['idProduit'] ?? '',
                  nomProduit: p['nomProduit'] ?? '',
                  unite: p['unite'] ?? '',
                  qteProduit: p['qteProduit'] ?? 0,
                  prixVente: p['prixVente'] ?? 0,
                  prixAchat: p['prixAchat'],
                  prixTotalProduit: p['prixTotalProduit'] ?? 0,
                ),
              )
              .toList() ??
          [],
    );
  }
}

/// Modèle pour les produits dans un magasin
class ProduitMagasin {
  final String idProduit;
  final String nomProduit;
  final String categorie;
  final String categorieId;
  final String unite;
  final bool isActif;
  final num qte;
  num? qteCritique;
  final String reference;
  final List<Map<String, dynamic>> prixVente;
  final List<Map<String, dynamic>> prixAchat;

  ProduitMagasin({
    required this.idProduit,
    required this.nomProduit,
    required this.categorie,
    required this.categorieId,
    required this.unite,
    this.isActif = true,
    this.qte = 0,
    this.reference = '',
    required this.prixVente,
    required this.prixAchat,
    this.qteCritique,
  });
}

// Modèle pour un produit à transférer
class ProduitTransfert {
  final TextEditingController quantityController;
  final TextEditingController priceController;
  final TextEditingController unitPriceController;
  String? produitId;
  String? produitNom;
  String unite;

  ProduitTransfert({this.produitId, this.produitNom, this.unite = 'Pièce'})
    : quantityController = TextEditingController(text: "1"),
      priceController = TextEditingController(text: "0"),
      unitPriceController = TextEditingController(text: "0");

  // Méthode pour libérer les ressources
  void dispose() {
    quantityController.dispose();
    priceController.dispose();
    unitPriceController.dispose();
  }

  // Convertir en Map pour faciliter l'envoi vers Firestore
  Map<String, dynamic> toMap() {
    return {
      'produitId': produitId,
      'produitNom': produitNom,
      'quantite': double.tryParse(quantityController.text) ?? 0,
      'prixAchat': double.tryParse(priceController.text) ?? 0,
      'prixVente': double.tryParse(unitPriceController.text) ?? 0,
      'unite': unite,
      'totalAchat':
          (double.tryParse(quantityController.text) ?? 0) *
          (double.tryParse(priceController.text) ?? 0),
    };
  }

  // Vérifier si ce produit est valide pour un transfert
  bool estValide() {
    return produitId != null &&
        produitNom != null &&
        (double.tryParse(quantityController.text) ?? 0) > 0;
  }
}

// Modèle de données simplifié pour un transfert
class TransfertData {
  final String id;
  final String magasinSourceId;
  final String magasinSourceNom;
  final String magasinDestinationId;
  final String magasinDestinationNom;
  final DateTime dateTransfert;
  final int nombreProduits;
  final double montantTotal;
  final String status;
  final String utilisateurNom;
  final String? commentaire;
  final String typeAffichage;
  final int priorite;
  final String badgeColor;
  final String badgeText;

  TransfertData({
    required this.id,
    required this.magasinSourceId,
    required this.magasinSourceNom,
    required this.magasinDestinationId,
    required this.magasinDestinationNom,
    required this.dateTransfert,
    required this.nombreProduits,
    required this.montantTotal,
    required this.status,
    required this.utilisateurNom,
    this.commentaire,
    required this.typeAffichage,
    required this.priorite,
    required this.badgeColor,
    required this.badgeText,
  });
}
