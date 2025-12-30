import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';

class IconesProduitsForestiersPulverisation {
  // Singleton pattern
  static final IconesProduitsForestiersPulverisation _instance =
      IconesProduitsForestiersPulverisation._internal();
  factory IconesProduitsForestiersPulverisation() => _instance;
  IconesProduitsForestiersPulverisation._internal();

  // Liste des icônes spécifiques aux produits d'entretien forestier et pulvérisation
  final List<IconModel> icones = [
    // CATÉGORIE: PRODUITS CHIMIQUES
    IconModel(
      nom: 'Produits Chimiques',
      icone: Icons.science,
      categorie: 'Chimiques',
    ),
    IconModel(
      nom: 'Pesticides',
      icone: Icons.bug_report,
      categorie: 'Chimiques',
    ),
    IconModel(
      nom: 'Fongicides',
      icone: Icons.spa,
      categorie: 'Chimiques',
    ),
    IconModel(
      nom: 'Herbicides',
      icone: Icons.grass,
      categorie: 'Chimiques',
    ),
    IconModel(
      nom: 'Engrais',
      icone: Icons.eco,
      categorie: 'Chimiques',
    ),
    IconModel(
      nom: 'Solutions',
      icone: Icons.invert_colors,
      categorie: 'Chimiques',
    ),
    IconModel(
      nom: 'Laboratoire',
      icone: Icons.biotech,
      categorie: 'Chimiques',
    ),
    IconModel(
      nom: 'Analyse',
      icone: Icons.analytics,
      categorie: 'Chimiques',
    ),

    // CATÉGORIE: ÉQUIPEMENTS DE PULVÉRISATION
    IconModel(
      nom: 'Pulvérisateur',
      icone: Icons.water_damage,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Pulvérisateur à Dos',
      icone: Icons.backpack,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Appareil',
      icone: Icons.precision_manufacturing,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Atomiseur',
      icone: Icons.blur_on,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Buses',
      icone: Icons.settings_input_component,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Pompes',
      icone: Icons.waves,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Tuyaux',
      icone: Icons.timeline,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Réservoirs',
      icone: Icons.ballot,
      categorie: 'Pulvérisation',
    ),
    IconModel(
      nom: 'Filtre',
      icone: Icons.filter_alt,
      categorie: 'Pulvérisation',
    ),

    // CATÉGORIE: ÉQUIPEMENTS DE PROTECTION
    IconModel(
      nom: 'Protection',
      icone: Icons.security,
      categorie: 'Protection',
    ),
    IconModel(
      nom: 'Masque',
      icone: Icons.face,
      categorie: 'Protection',
    ),
    IconModel(
      nom: 'Gants',
      icone: Icons.front_hand,
      categorie: 'Protection',
    ),
    IconModel(
      nom: 'Combinaison',
      icone: Icons.accessibility_new,
      categorie: 'Protection',
    ),
    IconModel(
      nom: 'Lunettes',
      icone: Icons.visibility,
      categorie: 'Protection',
    ),
    IconModel(
      nom: 'Bottes',
      icone: Icons.hiking,
      categorie: 'Protection',
    ),
    IconModel(
      nom: 'Kit Sécurité',
      icone: Icons.health_and_safety,
      categorie: 'Protection',
    ),

    // CATÉGORIE: ENTRETIEN DES PLANTATIONS
    IconModel(
      nom: 'Plantation',
      icone: Icons.park,
      categorie: 'Plantation',
    ),
    IconModel(
      nom: 'Arrosage',
      icone: Icons.water,
      categorie: 'Plantation',
    ),
    IconModel(
      nom: 'Taille',
      icone: Icons.content_cut,
      categorie: 'Plantation',
    ),
    IconModel(
      nom: 'Désherbage',
      icone: Icons.format_clear,
      categorie: 'Plantation',
    ),
    IconModel(
      nom: 'Croissance',
      icone: Icons.trending_up,
      categorie: 'Plantation',
    ),
    IconModel(
      nom: 'Surveillance',
      icone: Icons.visibility,
      categorie: 'Plantation',
    ),
    IconModel(
      nom: 'Plan',
      icone: Icons.map,
      categorie: 'Plantation',
    ),

    // CATÉGORIE: STOCKAGE ET TRANSPORT
    IconModel(
      nom: 'Stockage',
      icone: Icons.warehouse,
      categorie: 'Stockage',
    ),
    IconModel(
      nom: 'Conteneur',
      icone: Icons.inventory_2,
      categorie: 'Stockage',
    ),
    IconModel(
      nom: 'Bidon',
      icone: Icons.local_drink,
      categorie: 'Stockage',
    ),
    IconModel(
      nom: 'Transport',
      icone: Icons.local_shipping,
      categorie: 'Stockage',
    ),
    IconModel(
      nom: 'Manutention',
      icone: Icons.swap_vert,
      categorie: 'Stockage',
    ),
    IconModel(
      nom: 'Étiquetage',
      icone: Icons.label,
      categorie: 'Stockage',
    ),
    IconModel(
      nom: 'Inventaire',
      icone: Icons.inventory,
      categorie: 'Stockage',
    ),

    // CATÉGORIE: MESURE ET ANALYSE
    IconModel(
      nom: 'Mesure',
      icone: Icons.straighten,
      categorie: 'Mesure',
    ),
    IconModel(
      nom: 'Pesée',
      icone: Icons.scale,
      categorie: 'Mesure',
    ),
    IconModel(
      nom: 'Dosage',
      icone: Icons.speed,
      categorie: 'Mesure',
    ),
    IconModel(
      nom: 'Calibrage',
      icone: Icons.tune,
      categorie: 'Mesure',
    ),
    IconModel(
      nom: 'Test',
      icone: Icons.checklist,
      categorie: 'Mesure',
    ),
    IconModel(
      nom: 'Évaluation',
      icone: Icons.assessment,
      categorie: 'Mesure',
    ),

    // CATÉGORIE: VENTE ET SERVICES
    IconModel(
      nom: 'Vente',
      icone: Icons.point_of_sale,
      categorie: 'Commercial',
    ),
    IconModel(
      nom: 'Service',
      icone: Icons.miscellaneous_services,
      categorie: 'Commercial',
    ),
    IconModel(
      nom: 'Conseil',
      icone: Icons.support_agent,
      categorie: 'Commercial',
    ),
    IconModel(
      nom: 'Formation',
      icone: Icons.school,
      categorie: 'Commercial',
    ),
    IconModel(
      nom: 'Livraison',
      icone: Icons.local_shipping,
      categorie: 'Commercial',
    ),
    IconModel(
      nom: 'Client',
      icone: Icons.people,
      categorie: 'Commercial',
    ),
    IconModel(
      nom: 'Fournisseur',
      icone: Icons.business,
      categorie: 'Commercial',
    ),
    IconModel(
      nom: 'Facture',
      icone: Icons.receipt_long,
      categorie: 'Commercial',
    ),

    // CATÉGORIE: PRODUITS BRUTS
    IconModel(
      nom: 'Produits Bruts',
      icone: Icons.category,
      categorie: 'Bruts',
    ),
    IconModel(
      nom: 'Graines',
      icone: Icons.grain,
      categorie: 'Bruts',
    ),
    IconModel(
      nom: 'Plants',
      icone: Icons.emoji_nature,
      categorie: 'Bruts',
    ),
    IconModel(
      nom: 'Semences',
      icone: Icons.filter_vintage,
      categorie: 'Bruts',
    ),
    IconModel(
      nom: 'Terre',
      icone: Icons.landscape,
      categorie: 'Bruts',
    ),
    IconModel(
      nom: 'Paillis',
      icone: Icons.format_color_fill,
      categorie: 'Bruts',
    ),
    IconModel(
      nom: 'Compost',
      icone: Icons.compost,
      categorie: 'Bruts',
    ),
    IconModel(
      nom: 'Minéraux',
      icone: Icons.toll,
      categorie: 'Bruts',
    ),

    // CATÉGORIE: MAINTENANCE ET RÉPARATION
    IconModel(
      nom: 'Maintenance',
      icone: Icons.build,
      categorie: 'Maintenance',
    ),
    IconModel(
      nom: 'Réparation',
      icone: Icons.handyman,
      categorie: 'Maintenance',
    ),
    IconModel(
      nom: 'Pièces',
      icone: Icons.settings_suggest,
      categorie: 'Maintenance',
    ),
    IconModel(
      nom: 'Outils',
      icone: Icons.construction,
      categorie: 'Maintenance',
    ),
    IconModel(
      nom: 'Nettoyage',
      icone: Icons.cleaning_services,
      categorie: 'Maintenance',
    ),
    IconModel(
      nom: 'Diagnostic',
      icone: Icons.search,
      categorie: 'Maintenance',
    ),
  ];

  // Méthodes utilitaires
  // Méthodes utilitaires originales

  // Obtenir toutes les catégories disponibles
  List<String> getCategories() {
    final Set<String> categories = {};
    for (var icone in icones) {
      categories.add(icone.categorie);
    }
    return categories.toList()..sort();
  }

  // Obtenir les icônes d'une catégorie spécifique
  List<IconModel> getIconesByCategorie(String categorie) {
    return icones.where((icone) => icone.categorie == categorie).toList();
  }

  // Rechercher des icônes par nom
  List<IconModel> searchIcones(String query) {
    if (query.isEmpty) return icones;

    final String queryLower = query.toLowerCase();
    return icones
        .where((icone) =>
            icone.nom.toLowerCase().contains(queryLower) ||
            icone.categorie.toLowerCase().contains(queryLower))
        .toList();
  }

  // Obtenir le nom d'une icône à partir de son IconData
  String getIconName(IconData iconData) {
    for (var icone in icones) {
      if (icone.icone == iconData) {
        return icone.nom;
      }
    }
    return "Icône inconnue";
  }

  // Obtenir une icône par son nom
  IconData? getIconByName(String name) {
    if (name.isEmpty) return null;

    final String nameLower = name.trim().toLowerCase();
    final matches =
        icones.where((icone) => icone.nom.toLowerCase() == nameLower);
    return matches.isNotEmpty ? matches.first.icone : null;
  }

  // Convertir en liste simple d'IconData pour des widgets qui demandent juste une liste d'icônes
  List<IconData> getAllIconsData() {
    return icones.map((icone) => icone.icone).toList();
  }

  // === Nouvelles méthodes pour l'intégration Firebase ===

  /// Convertir une IconData en Map pour le stockage dans Firebase
  Map<String, dynamic> iconDataToMap(IconData iconData) {
    final String iconName = getIconName(iconData);
    final IconModel? iconModel = icones.firstWhere(
      (icone) => icone.icone == iconData,
      orElse: () => IconModel(
        nom: 'Icône inconnue',
        icone: Icons.help_outline,
        categorie: 'Autre',
      ),
    );

    return {
      'nom': iconName,
      'categorie': iconModel!.categorie,
    };
  }

  /// Récupérer toutes les informations d'une icône à partir de son nom
  IconModel? getIconModelByName(String name) {
    if (name.isEmpty) return null;

    final String nameLower = name.trim().toLowerCase();
    final matches =
        icones.where((icone) => icone.nom.toLowerCase() == nameLower);
    return matches.isNotEmpty ? matches.first : null;
  }

  /// Vérifier si une icône existe dans notre collection par son nom
  bool iconExistsByName(String name) {
    return getIconByName(name) != null;
  }

  /// Obtenir l'icône par défaut (utilisée quand une icône est introuvable)
  IconData getDefaultIcon() {
    return Icons.category;
  }

  /// Convertir un codage numérique d'icône en IconData (si implémenté à l'avenir)
  /// Utile si vous décidez de stocker les icônes sous forme numérique dans Firebase
  IconData? getIconByCode(int? code) {
    if (code == null) return null;

    // Cette implémentation suppose que vous stockez un code qui peut être
    // converti en IconData. Pour l'instant, c'est un placeholder.
    // Icons.Icon() ne fonctionne pas directement, donc c'est une méthode à développer.
    return null;
  }

  /// Obtenir la catégorie d'une icône à partir de son IconData
  String getCategorieFromIconData(IconData iconData) {
    for (var icone in icones) {
      if (icone.icone == iconData) {
        return icone.categorie;
      }
    }
    return "Autre";
  }

  /// Trouver l'icône la plus similaire en cas d'incompatibilité
  /// (utile si vous avez des icônes qui changent entre les versions de l'application)
  IconData findSimilarIcon(String name) {
    // D'abord, essayer de trouver une correspondance exacte
    final directMatch = getIconByName(name);
    if (directMatch != null) return directMatch;

    // Sinon, essayer de trouver une correspondance partielle
    final String nameLower = name.toLowerCase();
    for (var icone in icones) {
      if (icone.nom.toLowerCase().contains(nameLower) ||
          nameLower.contains(icone.nom.toLowerCase())) {
        return icone.icone;
      }
    }

    // Si aucune correspondance n'est trouvée, retourner une icône par défaut
    // en fonction de la première partie du nom qui pourrait indiquer la catégorie
    if (nameLower.contains('chimique') || nameLower.contains('produit'))
      return Icons.science;
    if (nameLower.contains('pulv') || nameLower.contains('spray'))
      return Icons.water_damage;
    if (nameLower.contains('protec')) return Icons.security;
    if (nameLower.contains('plant')) return Icons.park;
    if (nameLower.contains('stock')) return Icons.warehouse;
    if (nameLower.contains('mesure')) return Icons.straighten;
    if (nameLower.contains('vente') || nameLower.contains('commerc'))
      return Icons.point_of_sale;
    if (nameLower.contains('brut')) return Icons.category;
    if (nameLower.contains('maint') || nameLower.contains('repar'))
      return Icons.build;

    // Icône générique de catégorie par défaut
    return Icons.category;
  }
}

// Extension pour faciliter la conversion entre IconData et représentation Firebase
extension IconDataFirebaseExtension on IconData {
  // Convertir IconData en format stockable dans Firebase
  Map<String, dynamic> toFirebaseMap() {
    final IconesProduitsForestiersPulverisation iconesData =
        IconesProduitsForestiersPulverisation();
    return iconesData.iconDataToMap(this);
  }

  // Obtenir le nom de l'icône pour le stockage dans Firebase
  String toIconName() {
    final IconesProduitsForestiersPulverisation iconesData =
        IconesProduitsForestiersPulverisation();
    return iconesData.getIconName(this);
  }
}

// Extension pour faciliter la récupération des icônes depuis Firebase
extension StringIconExtension on String {
  // Convertir un nom d'icône stocké dans Firebase en IconData
  IconData? toIconData() {
    final IconesProduitsForestiersPulverisation iconesData =
        IconesProduitsForestiersPulverisation();
    return iconesData.getIconByName(this);
  }

  // Convertir en IconData, avec une icône de secours en cas d'échec
  IconData toIconDataWithFallback() {
    final iconData = this.toIconData();
    return iconData ?? Icons.category;
  }

  // Trouver une icône similaire même si le nom exact n'est pas trouvé
  IconData toSimilarIconData() {
    final IconesProduitsForestiersPulverisation iconesData =
        IconesProduitsForestiersPulverisation();
    return iconesData.findSimilarIcon(this);
  }
}
