import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

/// Modèle pour le stock des produits dans l'entrepôt Yedie avec segmentation par magasin
class StockProduitYedie {
  final String idStock;
  final String idProduit;
  final String nomProduit;
  final String? imageUrl;
  final String idEntreprise;
  final String nomEntreprise;

  // NOUVEAUX CHAMPS pour segmentation par magasin
  final String idMagasin;
  final String nomMagasin;

  // Informations de stockage essentielles
  final num quantiteEnStock;
  final String unite; // 'Pièce', 'Kg', 'Litre', 'Carton', etc.
  final String? emplacement; // Zone dans l'entrepôt/magasin
  final DateTime? datePeremption;

  // Informations du produit (dénormalisées pour performance)
  final String? marque;
  final String? modele;
  final String? categorieNom;

  // Statut et gestion
  final bool isActif;
  final String? statut; // 'en_stock', 'rupture', 'alerte', 'perime'

  // Traçabilité
  final Timestamp dateCreation;
  final Timestamp? lastModified;
  final String? commentaires;

  // Informations de traçabilité des dernières opérations
  final String? lastEntreeCode;
  final String? lastSortieCode;
  final Timestamp? lastEntreeDate;
  final Timestamp? lastSortieDate;

  StockProduitYedie({
    required this.idStock,
    required this.idProduit,
    required this.nomProduit,
    this.imageUrl,
    required this.idEntreprise,
    required this.nomEntreprise,
    required this.idMagasin, // NOUVEAU - OBLIGATOIRE
    required this.nomMagasin, // NOUVEAU - OBLIGATOIRE
    required this.quantiteEnStock,
    required this.unite,
    this.emplacement,
    this.datePeremption,
    this.marque,
    this.modele,
    this.categorieNom,
    this.isActif = true,
    this.statut,
    required this.dateCreation,
    this.lastModified,
    this.commentaires,
    this.lastEntreeCode,
    this.lastSortieCode,
    this.lastEntreeDate,
    this.lastSortieDate,
  });

  // Méthode pour obtenir le nom de la collection de stock spécifique au magasin
  String get collectionStockMagasin => 'produits_stock_$idMagasin';

  factory StockProduitYedie.fromMap(Map<String, dynamic> map) {
    return StockProduitYedie(
      idStock: map['idStock'] ?? '',
      idProduit: map['idProduit'] ?? '',
      nomProduit: map['nomProduit'] ?? '',
      imageUrl: map['imageUrl'],
      idEntreprise: map['idEntreprise'] ?? '',
      nomEntreprise: map['nomEntreprise'] ?? '',
      idMagasin: map['idMagasin'] ?? '', // NOUVEAU
      nomMagasin: map['nomMagasin'] ?? '', // NOUVEAU
      quantiteEnStock: map['quantiteEnStock'] ?? 0,
      unite: map['unite'] ?? 'Pièce',
      emplacement: map['emplacement'],
      datePeremption: map['datePeremption'] != null
          ? DateTime.fromMillisecondsSinceEpoch(map['datePeremption'])
          : null,
      marque: map['marque'],
      modele: map['modele'],
      categorieNom: map['categorieNom'],
      isActif: map['isActif'] ?? true,
      statut: map['statut'],
      dateCreation: map['dateCreation'] ?? Timestamp.now(),
      lastModified: map['lastModified'],
      commentaires: map['commentaires'],
      lastEntreeCode: map['lastEntreeCode'], // NOUVEAU
      lastSortieCode: map['lastSortieCode'], // NOUVEAU
      lastEntreeDate: map['lastEntreeDate'], // NOUVEAU
      lastSortieDate: map['lastSortieDate'], // NOUVEAU
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'idStock': idStock,
      'idProduit': idProduit,
      'nomProduit': nomProduit,
      'imageUrl': imageUrl,
      'idEntreprise': idEntreprise,
      'nomEntreprise': nomEntreprise,
      'idMagasin': idMagasin, // NOUVEAU
      'nomMagasin': nomMagasin, // NOUVEAU
      'quantiteEnStock': quantiteEnStock,
      'unite': unite,
      'emplacement': emplacement,
      'datePeremption': datePeremption?.millisecondsSinceEpoch,
      'marque': marque,
      'modele': modele,
      'categorieNom': categorieNom,
      'isActif': isActif,
      'statut': statut,
      'dateCreation': dateCreation,
      'lastModified': lastModified,
      'commentaires': commentaires,
      'lastEntreeCode': lastEntreeCode, // NOUVEAU
      'lastSortieCode': lastSortieCode, // NOUVEAU
      'lastEntreeDate': lastEntreeDate, // NOUVEAU
      'lastSortieDate': lastSortieDate, // NOUVEAU
    };
  }

  /// Créer une copie avec des modifications
  StockProduitYedie copyWith({
    String? idStock,
    String? idProduit,
    String? nomProduit,
    String? imageUrl,
    String? idEntreprise,
    String? nomEntreprise,
    String? idMagasin, // NOUVEAU
    String? nomMagasin, // NOUVEAU
    num? quantiteEnStock,
    String? unite,
    String? emplacement,
    DateTime? datePeremption,
    String? marque,
    String? modele,
    String? categorieNom,
    bool? isActif,
    String? statut,
    Timestamp? dateCreation,
    Timestamp? lastModified,
    String? commentaires,
    String? lastEntreeCode, // NOUVEAU
    String? lastSortieCode, // NOUVEAU
    Timestamp? lastEntreeDate, // NOUVEAU
    Timestamp? lastSortieDate, // NOUVEAU
  }) {
    return StockProduitYedie(
      idStock: idStock ?? this.idStock,
      idProduit: idProduit ?? this.idProduit,
      nomProduit: nomProduit ?? this.nomProduit,
      imageUrl: imageUrl ?? this.imageUrl,
      idEntreprise: idEntreprise ?? this.idEntreprise,
      nomEntreprise: nomEntreprise ?? this.nomEntreprise,
      idMagasin: idMagasin ?? this.idMagasin, // NOUVEAU
      nomMagasin: nomMagasin ?? this.nomMagasin, // NOUVEAU
      quantiteEnStock: quantiteEnStock ?? this.quantiteEnStock,
      unite: unite ?? this.unite,
      emplacement: emplacement ?? this.emplacement,
      datePeremption: datePeremption ?? this.datePeremption,
      marque: marque ?? this.marque,
      modele: modele ?? this.modele,
      categorieNom: categorieNom ?? this.categorieNom,
      isActif: isActif ?? this.isActif,
      statut: statut ?? this.statut,
      dateCreation: dateCreation ?? this.dateCreation,
      lastModified: lastModified ?? this.lastModified,
      commentaires: commentaires ?? this.commentaires,
      lastEntreeCode: lastEntreeCode ?? this.lastEntreeCode, // NOUVEAU
      lastSortieCode: lastSortieCode ?? this.lastSortieCode, // NOUVEAU
      lastEntreeDate: lastEntreeDate ?? this.lastEntreeDate, // NOUVEAU
      lastSortieDate: lastSortieDate ?? this.lastSortieDate, // NOUVEAU
    );
  }

  /// Créer un nouveau stock pour un magasin spécifique
  static StockProduitYedie creerPourMagasin({
    required String idProduit,
    required String nomProduit,
    required String idEntreprise,
    required String nomEntreprise,
    required String idMagasin,
    required String nomMagasin,
    required num quantiteInitiale,
    required String unite,
    String? imageUrl,
    String? marque,
    String? modele,
    String? categorieNom,
    String? emplacement,
    DateTime? datePeremption,
    String? commentaires,
  }) {
    final idStock = '$idProduit-$idMagasin'; // ID composite

    return StockProduitYedie(
      idStock: idStock,
      idProduit: idProduit,
      nomProduit: nomProduit,
      imageUrl: imageUrl,
      idEntreprise: idEntreprise,
      nomEntreprise: nomEntreprise,
      idMagasin: idMagasin,
      nomMagasin: nomMagasin,
      quantiteEnStock: quantiteInitiale,
      unite: unite,
      emplacement: emplacement,
      datePeremption: datePeremption,
      marque: marque,
      modele: modele,
      categorieNom: categorieNom,
      isActif: true,
      statut: quantiteInitiale > 0 ? 'en_stock' : 'rupture',
      dateCreation: Timestamp.now(),
      lastModified: Timestamp.now(),
      commentaires: commentaires,
    );
  }

  /// Créer un stock avec mise à jour d'opération (entrée)
  static StockProduitYedie creerAvecEntree({
    required String idProduit,
    required String nomProduit,
    required String idEntreprise,
    required String nomEntreprise,
    required String idMagasin,
    required String nomMagasin,
    required num quantiteInitiale,
    required String unite,
    required String codeEntree,
    String? imageUrl,
    String? marque,
    String? modele,
    String? categorieNom,
    String? emplacement,
    DateTime? datePeremption,
    String? commentaires,
  }) {
    final stock = creerPourMagasin(
      idProduit: idProduit,
      nomProduit: nomProduit,
      idEntreprise: idEntreprise,
      nomEntreprise: nomEntreprise,
      idMagasin: idMagasin,
      nomMagasin: nomMagasin,
      quantiteInitiale: quantiteInitiale,
      unite: unite,
      imageUrl: imageUrl,
      marque: marque,
      modele: modele,
      categorieNom: categorieNom,
      emplacement: emplacement,
      datePeremption: datePeremption,
      commentaires: commentaires,
    );

    return stock.copyWith(
      lastEntreeCode: codeEntree,
      lastEntreeDate: Timestamp.now(),
    );
  }

  /// Mettre à jour le stock après une entrée
  StockProduitYedie apresEntree({
    required num quantiteAjoutee,
    required String codeEntree,
    String? nouveauCommentaire,
  }) {
    final nouvelleQuantite = quantiteEnStock + quantiteAjoutee;

    return copyWith(
      quantiteEnStock: nouvelleQuantite,
      statut: nouvelleQuantite > 0 ? 'en_stock' : 'rupture',
      lastModified: Timestamp.now(),
      lastEntreeCode: codeEntree,
      lastEntreeDate: Timestamp.now(),
      commentaires: nouveauCommentaire ?? commentaires,
    );
  }

  /// Mettre à jour le stock après une sortie
  StockProduitYedie apresSortie({
    required num quantiteRetiree,
    required String codeSortie,
    String? nouveauCommentaire,
  }) {
    final nouvelleQuantite = quantiteEnStock - quantiteRetiree;

    return copyWith(
      quantiteEnStock: nouvelleQuantite < 0 ? 0 : nouvelleQuantite,
      statut: nouvelleQuantite <= 0 ? 'rupture' : 'en_stock',
      lastModified: Timestamp.now(),
      lastSortieCode: codeSortie,
      lastSortieDate: Timestamp.now(),
      commentaires: nouveauCommentaire ?? commentaires,
    );
  }

  /// Vérifier si le stock est en rupture
  bool get estEnRupture {
    return quantiteEnStock <= 0;
  }

  /// Vérifier si le produit est périmé
  bool get estPerime {
    if (datePeremption == null) return false;
    return DateTime.now().isAfter(datePeremption!);
  }

  /// Obtenir le nombre de jours avant péremption
  int? get joursAvantPeremption {
    if (datePeremption == null) return null;
    return datePeremption!.difference(DateTime.now()).inDays;
  }

  /// Vérifier si le produit approche de la péremption (moins de 30 jours)
  bool get prochePeremption {
    final jours = joursAvantPeremption;
    if (jours == null) return false;
    return jours <= 30 && jours > 0;
  }

  /// Obtenir le statut automatique basé sur les conditions
  String get statutAutomatique {
    if (!isActif) return 'inactif';
    if (estPerime) return 'perime';
    if (estEnRupture) return 'rupture';
    if (prochePeremption) return 'alerte';
    return 'en_stock';
  }

  /// Obtenir le nom complet du produit (avec marque si disponible)
  String get nomCompletProduit {
    if (marque != null && marque!.isNotEmpty) {
      return '$marque $nomProduit';
    }
    return nomProduit;
  }

  /// Obtenir l'identifiant complet avec magasin
  String get identifiantComplet {
    return '$nomProduit - $nomMagasin';
  }

  /// Obtenir l'emplacement formaté avec magasin
  String get emplacementFormatte {
    final emp = emplacement ?? 'Non défini';
    return '$emp (Magasin: $nomMagasin)';
  }

  /// Obtenir la date de péremption formatée
  String get datePeremptionFormatee {
    if (datePeremption == null) return 'Sans limite';

    return '${datePeremption!.day.toString().padLeft(2, '0')}/'
        '${datePeremption!.month.toString().padLeft(2, '0')}/'
        '${datePeremption!.year}';
  }

  /// Obtenir le stock formaté avec unité
  String get stockFormatte {
    return '${quantiteEnStock} ${unite}';
  }

  /// Obtenir le stock formaté avec magasin
  String get stockFormatteAvecMagasin {
    return '${quantiteEnStock} ${unite} - $nomMagasin';
  }

  /// Vérifier si le produit a une image
  bool get aUneImage {
    return imageUrl != null && imageUrl!.isNotEmpty;
  }

  /// Obtenir la couleur du statut
  Color get couleurStatut {
    switch (statutAutomatique) {
      case 'rupture':
        return Colors.red;
      case 'alerte':
        return Colors.orange;
      case 'perime':
        return Colors.purple;
      case 'inactif':
        return Colors.grey;
      default:
        return Colors.green;
    }
  }

  /// Obtenir l'icône du statut
  IconData get iconeStatut {
    switch (statutAutomatique) {
      case 'rupture':
        return Icons.warning;
      case 'alerte':
        return Icons.access_time;
      case 'perime':
        return Icons.dangerous;
      case 'inactif':
        return Icons.pause_circle;
      default:
        return Icons.check_circle;
    }
  }

  /// Obtenir le libellé du statut
  String get libelleStatut {
    switch (statutAutomatique) {
      case 'rupture':
        return 'En rupture';
      case 'alerte':
        return 'Alerte péremption';
      case 'perime':
        return 'Périmé';
      case 'inactif':
        return 'Inactif';
      default:
        return 'En stock';
    }
  }

  /// Vérifier si des opérations récentes ont eu lieu
  bool get aDesOperationsRecentes {
    final maintenant = DateTime.now();
    final limiteRecente = maintenant.subtract(const Duration(days: 7));

    return (lastEntreeDate != null &&
            lastEntreeDate!.toDate().isAfter(limiteRecente)) ||
        (lastSortieDate != null &&
            lastSortieDate!.toDate().isAfter(limiteRecente));
  }

  /// Obtenir la dernière opération (entrée ou sortie)
  Map<String, dynamic>? get derniereOperation {
    DateTime? derniereEntree = lastEntreeDate?.toDate();
    DateTime? derniereSortie = lastSortieDate?.toDate();

    if (derniereEntree == null && derniereSortie == null) {
      return null;
    }

    if (derniereEntree != null && derniereSortie != null) {
      if (derniereEntree.isAfter(derniereSortie)) {
        return {
          'type': 'entrée',
          'date': derniereEntree,
          'code': lastEntreeCode,
          'magasin': nomMagasin,
        };
      } else {
        return {
          'type': 'sortie',
          'date': derniereSortie,
          'code': lastSortieCode,
          'magasin': nomMagasin,
        };
      }
    }

    if (derniereEntree != null) {
      return {
        'type': 'entrée',
        'date': derniereEntree,
        'code': lastEntreeCode,
        'magasin': nomMagasin,
      };
    } else {
      return {
        'type': 'sortie',
        'date': derniereSortie,
        'code': lastSortieCode,
        'magasin': nomMagasin,
      };
    }
  }

  /// Obtenir le résumé des opérations récentes
  String get resumeOperationsRecentes {
    final operation = derniereOperation;
    if (operation == null) {
      return 'Aucune opération récente';
    }

    final type = operation['type'];
    final code = operation['code'];
    final date = operation['date'] as DateTime;
    final joursEcoules = DateTime.now().difference(date).inDays;

    String delai;
    if (joursEcoules == 0) {
      delai = "aujourd'hui";
    } else if (joursEcoules == 1) {
      delai = "hier";
    } else {
      delai = "il y a $joursEcoules jours";
    }

    return 'Dernière $type ($code) - $delai';
  }

  /// Obtenir les informations complètes du magasin
  Map<String, String> get infoMagasin {
    return {
      'id': idMagasin,
      'nom': nomMagasin,
      'collection': collectionStockMagasin,
    };
  }

  /// Obtenir les statistiques du stock
  Map<String, dynamic> get statistiques {
    return {
      'produit': nomCompletProduit,
      'magasin': nomMagasin,
      'quantiteStock': quantiteEnStock,
      'unite': unite,
      'statut': statutAutomatique,
      'estActif': isActif,
      'estEnRupture': estEnRupture,
      'estPerime': estPerime,
      'prochePeremption': prochePeremption,
      'joursAvantPeremption': joursAvantPeremption,
      'aOperationsRecentes': aDesOperationsRecentes,
      'derniereOperation': derniereOperation,
      'emplacement': emplacement,
      'dateCreation': dateCreation.toDate(),
      'lastModified': lastModified?.toDate(),
    };
  }

  /// Valider la cohérence des données
  bool get estValide {
    return idStock.isNotEmpty &&
        idProduit.isNotEmpty &&
        nomProduit.isNotEmpty &&
        idEntreprise.isNotEmpty &&
        idMagasin.isNotEmpty &&
        nomMagasin.isNotEmpty &&
        unite.isNotEmpty &&
        quantiteEnStock >= 0;
  }

  /// Obtenir les alertes du produit
  List<String> get alertes {
    List<String> alertes = [];

    if (!estValide) {
      alertes.add('Données invalides ou incomplètes');
    }

    if (estEnRupture) {
      alertes.add('Produit en rupture de stock');
    }

    if (estPerime) {
      alertes.add('Produit périmé');
    } else if (prochePeremption) {
      final jours = joursAvantPeremption!;
      alertes.add('Péremption dans $jours jour${jours > 1 ? 's' : ''}');
    }

    if (!isActif) {
      alertes.add('Produit inactif');
    }

    return alertes;
  }

  @override
  String toString() {
    return 'StockProduitYedie(id: $idStock, produit: $nomProduit, entreprise: $nomEntreprise, magasin: $nomMagasin, quantite: $quantiteEnStock $unite, statut: $statutAutomatique)';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;

    return other is StockProduitYedie &&
        other.idStock == idStock &&
        other.idMagasin == idMagasin; // Comparaison avec magasin
  }

  @override
  int get hashCode {
    return Object.hash(idStock, idMagasin); // Hash avec magasin
  }
}
