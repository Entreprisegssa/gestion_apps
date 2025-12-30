import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/variable/couleur.dart';

class DonneesProduitEcranDeGestionEtCategoriproduit {
  // Singleton pattern
  static final DonneesProduitEcranDeGestionEtCategoriproduit _instance =
      DonneesProduitEcranDeGestionEtCategoriproduit._internal();
  factory DonneesProduitEcranDeGestionEtCategoriproduit() => _instance;
  DonneesProduitEcranDeGestionEtCategoriproduit._internal();

  // Listes vides qui seront remplies depuis Firebase
  final List<CategorieProduit> categories = [];
  final List<ModelPorduitEcranDeLecranDeGestion> produits = [];

  // Helpers Firebase
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Méthode pour charger les produits depuis Firebase
  Future<void> chargerProduits() async {
    try {
      final QuerySnapshot querySnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'produits',
      );

      // Vider la liste existante
      produits.clear();

      // Remplir avec les données de Firebase
      for (final doc in querySnapshot.docs) {
        // Convertir en objet ModelPorduitEcranDeLecranDeGestion
        ModelPorduitEcranDeLecranDeGestion produit =
            await _convertirDocumentVersModele(doc);
        produits.add(produit);
      }
    } catch (e) {
      print("Erreur lors du chargement des produits: $e");
    }
  }

  // Méthode pour charger les catégories depuis Firebase
  Future<void> chargerCategories() async {
    try {
      final QuerySnapshot querySnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'categories',
      );

      // Vider la liste existante
      categories.clear();

      for (final doc in querySnapshot.docs) {
        final data = doc.data() as Map<String, dynamic>;
        categories.add(CategorieProduit(
          idCategorie: doc.id,
          nomCategorie: data['nomCategorie'] ?? 'Sans nom',
          date: data['date'] ?? Timestamp.now(),
          isActif: data['isActif'] ?? true, // Récupérer le statut actif/inactif
          icon: _convertirStringVersIcone(data['iconString'] ?? 'bug_report'),
        ));
      }
    } catch (e) {
      print("Erreur lors du chargement des catégories: $e");
    }
  }

  // Méthode pour vérifier si des produits existent dans Firebase
  Future<bool> verifierProduitsExistent() async {
    try {
      final QuerySnapshot querySnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'produits',
        // Pas de paramètre limit si non supporté
      );

      return querySnapshot.docs.isNotEmpty;
    } catch (e) {
      print("Erreur lors de la vérification des produits: $e");
      return false;
    }
  }

  // Méthode pour convertir un document Firebase en modèle de produit
  Future<ModelPorduitEcranDeLecranDeGestion> _convertirDocumentVersModele(
      DocumentSnapshot doc) async {
    final data = doc.data() as Map<String, dynamic>;

    // Charger les prix de vente et d'achat
    List<PrixDeVenteProduit> historiquePrixVente = [];
    List<PrixDeAchatProduit> historiquePrixAchat = [];

    // Charger l'historique des prix de vente
    try {
      QuerySnapshot prixVenteSnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'produits/${doc.id}/prixVente',
      );

      for (var prixDoc in prixVenteSnapshot.docs) {
        final prixData = prixDoc.data() as Map<String, dynamic>;
        historiquePrixVente.add(PrixDeVenteProduit(
          prixVente: prixData['prixVente'] ?? 0,
          dateCreation: prixData['dateCreation'] ?? Timestamp.now(),
          creePar: prixData['creePar'] ?? 'Inconnu',
          creerParId: prixData['creerParId'] ?? '',
          note: prixData['note'] ?? '',
          dateEntreEnVigueur: prixData['dateEntreEnVigueur'] ?? Timestamp.now(),
        ));
      }
    } catch (e) {
      print("Erreur lors du chargement des prix de vente: $e");
    }

    // Charger l'historique des prix d'achat
    try {
      QuerySnapshot prixAchatSnapshot = await _firebaseHelper.getDocuments(
        collectionPath: 'produits/${doc.id}/prixAchat',
      );

      for (var prixDoc in prixAchatSnapshot.docs) {
        final prixData = prixDoc.data() as Map<String, dynamic>;
        historiquePrixAchat.add(PrixDeAchatProduit(
          prixAchat: prixData['prixAchat'] ?? 0,
          dateCreation: prixData['dateCreation'] ?? Timestamp.now(),
          creePar: prixData['creePar'] ?? 'Inconnu',
          creerParId: prixData['creerParId'] ?? '',
          note: prixData['note'] ?? '',
          fournisseurId: prixData['fournisseurId'],
        ));
      }
    } catch (e) {
      print("Erreur lors du chargement des prix d'achat: $e");
    }

    // Dans _convertirDocumentVersModele de DonneesProduitEcranDeGestionEtCategoriproduit
// Obtenir les catégories associées au produit
    List<CategorieProduit> categoriesProduit = [];

    // Si le produit a categorieNom et categorieId
    if (data['categorieNom'] != null && data['categorieId'] != null) {
      categoriesProduit.add(CategorieProduit(
        idCategorie: data['categorieId'],
        nomCategorie: data['categorieNom'],
        isActif: data['isActif'] ?? true, // Récupérer le statut actif/inactif
        date: data['date'] ?? Timestamp.now(),
        icon: _convertirStringVersIcone(data['iconName'] ?? 'category'),
      ));
    }
    return ModelPorduitEcranDeLecranDeGestion(
      id: doc.id,
      nomProduit: data['nomProduit'] ?? 'Produit sans nom',
      qteCritique: data['qteCritique'] ?? 0,
      qteEnStock: data['qteEnStock'] ?? 0,
      unites: data['unites'] ?? '',
      date: data['date'] ?? Timestamp.now(),
      reference: data['reference'],
      categorieproduit: categoriesProduit,
      imageProduit: data['imageProduit'],
      historiquePrixDeVente: historiquePrixVente,
      historiquePrixDachat: historiquePrixAchat,
      isActif: data['isActif'] ?? true,
    );
  }

  // Méthode pour convertir une chaîne en icône
  IconData _convertirStringVersIcone(String iconString) {
    switch (iconString) {
      case 'bug_report':
        return Icons.bug_report;
      case 'water_damage':
        return Icons.water_damage;
      case 'health_and_safety':
        return Icons.health_and_safety;
      case 'eco':
        return Icons.eco;
      default:
        return Icons.category;
    }
  }

  // Les autres méthodes existantes que vous souhaitez conserver
  // Méthode pour obtenir les catégories en format liste de strings
  List<String> getCategoriesNames() {
    final List<String> result = ['Tous'];
    result.addAll(categories.map((cat) => cat.nomCategorie).toList());
    return result;
  }

  // Filtrer par catégorie
  List<ModelPorduitEcranDeLecranDeGestion> getProduitsByCategorie(
      String? categorie) {
    if (categorie == null || categorie == 'Tous') {
      return produits;
    }

    // Trouver l'ID de la catégorie sélectionnée
    String? categorieId;
    for (var cat in categories) {
      if (cat.nomCategorie == categorie) {
        categorieId = cat.idCategorie;
        break;
      }
    }

    if (categorieId == null) {
      return produits; // Si la catégorie n'est pas trouvée, retourner tous les produits
    }

    // Filtrer les produits par ID de catégorie
    return produits.where((produit) {
      return produit.categorieproduit
          .any((cat) => cat.idCategorie == categorieId);
    }).toList();
  }

  // Obtenir les produits filtrés par recherche
  List<ModelPorduitEcranDeLecranDeGestion> getProduitsBySearch(String query) {
    if (query.isEmpty) {
      return produits;
    }

    final String searchLower = query.toLowerCase();

    return produits.where((produit) {
      return produit.nomProduit.toLowerCase().contains(searchLower) ||
          (produit.reference?.toLowerCase().contains(searchLower) ?? false);
    }).toList();
  }

  // Ajouter un prix de vente à un produit
  void ajouterPrixVente(String nomProduit, PrixDeVenteProduit nouveauPrix) {
    final index = produits.indexWhere((p) => p.nomProduit == nomProduit);
    if (index != -1) {
      produits[index].historiquePrixDeVente ??= [];
      produits[index].historiquePrixDeVente!.add(nouveauPrix);
    }
  }

  // Ajouter un prix d'achat à un produit
  void ajouterPrixAchat(String nomProduit, PrixDeAchatProduit nouveauPrix) {
    final index = produits.indexWhere((p) => p.nomProduit == nomProduit);
    if (index != -1) {
      produits[index].historiquePrixDachat ??= [];
      produits[index].historiquePrixDachat!.add(nouveauPrix);
    }
  }

  // Calculer les statistiques des prix
  Map<String, dynamic> calculerStatistiquesPrix() {
    double totalPrixAchat = 0;
    double totalPrixVente = 0;
    double totalMarge = 0;
    int produitsAvecPrix = 0;

    for (var produit in produits) {
      final prixVenteActuel = produit.prixVenteActuel;
      final prixAchatActuel = produit.prixAchatActuel;

      if (prixVenteActuel != null && prixAchatActuel != null) {
        produitsAvecPrix++;
        totalPrixAchat += prixAchatActuel.prixAchat;
        totalPrixVente += prixVenteActuel.prixVente;
        totalMarge += (prixVenteActuel.prixVente - prixAchatActuel.prixAchat);
      }
    }

    // Calculer la marge moyenne en pourcentage
    double margeMoyenne = 0;
    if (totalPrixAchat > 0) {
      margeMoyenne = (totalMarge / totalPrixAchat) * 100;
    }

    return {
      'totalPrixAchat': totalPrixAchat,
      'totalPrixVente': totalPrixVente,
      'totalMarge': totalMarge,
      'margeMoyenne': margeMoyenne,
      'produitsAvecPrix': produitsAvecPrix,
    };
  }
}

extension PrixExtensions on ModelPorduitEcranDeLecranDeGestion {
  // Obtenir le prix de vente actuel (le plus récent)
  PrixDeVenteProduit? get prixVenteActuel {
    if (historiquePrixDeVente == null || historiquePrixDeVente!.isEmpty)
      return null;

    return historiquePrixDeVente!.reduce((a, b) =>
        a.dateCreation.toDate().isAfter(b.dateCreation.toDate()) ? a : b);
  }

  // Obtenir le prix d'achat actuel (le plus récent)
  PrixDeAchatProduit? get prixAchatActuel {
    if (historiquePrixDachat == null || historiquePrixDachat!.isEmpty)
      return null;

    return historiquePrixDachat!.reduce((a, b) =>
        a.dateCreation.toDate().isAfter(b.dateCreation.toDate()) ? a : b);
  }

  // Calculer la marge actuelle
  double get marge {
    final prixVente = prixVenteActuel?.prixVente ?? 0;
    final prixAchat = prixAchatActuel?.prixAchat ?? 0;
    return prixVente - prixAchat;
  }

  // Calculer le pourcentage de marge actuel
  double get pourcentageMarge {
    final prixAchat = prixAchatActuel?.prixAchat ?? 0;
    if (prixAchat <= 0) return 0;
    return (marge / prixAchat) * 100;
  }

// Convertir le produit en Map pour l'affichage des prix
  Map<String, dynamic> toMapPrixRow() {
    // Obtenir la catégorie principale si disponible
    String? categorie = categorieproduit.isNotEmpty
        ? categorieproduit.first.nomCategorie
        : null;

    // Date de la dernière mise à jour
    DateTime? lastUpdated;
    if (prixVenteActuel != null && prixAchatActuel != null) {
      final dateVente = prixVenteActuel!.dateCreation.toDate();
      final dateAchat = prixAchatActuel!.dateCreation.toDate();
      lastUpdated = dateVente.isAfter(dateAchat) ? dateVente : dateAchat;
    } else if (prixVenteActuel != null) {
      lastUpdated = prixVenteActuel!.dateCreation.toDate();
    } else if (prixAchatActuel != null) {
      lastUpdated = prixAchatActuel!.dateCreation.toDate();
    }

    return {
      'id': nomProduit, // Utiliser le nom comme identifiant
      'name': nomProduit,
      'ref': reference ??
          (categorieproduit.isNotEmpty
              ? '${categorieproduit.first.nomCategorie.substring(0, 3).toUpperCase()}-${nomProduit.hashCode.toString().substring(0, 3)}'
              : 'REF-${nomProduit.hashCode.toString().substring(0, 3)}'),
      'category': categorie,
      'costPrice': prixAchatActuel?.prixAchat ?? 0,
      'sellingPrice': prixVenteActuel?.prixVente ?? 0,
      'margin': marge,
      'marginPercent': pourcentageMarge,
      'lastUpdated': lastUpdated,
    };
  }
}

/// Utilitaires pour les prix
class PrixUtils {
  // Singleton pattern
  static final PrixUtils _instance = PrixUtils._internal();
  factory PrixUtils() => _instance;
  PrixUtils._internal();

  // Formater un prix
  String formatPrice(double price) {
    return price.toStringAsFixed(0).replaceAllMapped(
          RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]} ',
        );
  }

  // Formater une date
  String formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  // Obtenir la couleur en fonction du pourcentage de marge
  Color getMarginPercentColor(double percent) {
    if (percent < 0) {
      return Colors.red;
    } else if (percent < 10) {
      return Colors.orange;
    } else if (percent < 20) {
      return Colors.amber.shade700;
    } else if (percent < 30) {
      return Colors.green.shade600;
    } else {
      return Colors.teal;
    }
  }

  // Obtenir la couleur en fonction de la marge
  Color getMarginColor(double margin) {
    if (margin < 0) {
      return Colors.red;
    } else if (margin > 0) {
      return Colors.green;
    } else {
      return Colors.grey;
    }
  }

  // Obtenir le facteur de largeur pour l'indicateur de marge
  double getWidthFactor(double percent) {
    if (percent <= 0) return 0.0;
    if (percent >= 40) return 1.0;
    return percent / 40;
  }

  // Obtenir la couleur en fonction de la catégorie
  Color getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'pesticides':
        return Colors.red.shade700;
      case 'pulvérisateurs':
        return Colors.blue.shade600;
      case 'équipements de protection':
        return Colors.orange.shade700;
      case 'engrais':
        return Colors.green.shade600;
      default:
        return AppColors.vert;
    }
  }
}
