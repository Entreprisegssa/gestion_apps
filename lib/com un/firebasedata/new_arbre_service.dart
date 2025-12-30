import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

/// Modèle pour une relation hiérarchique dans l'arbre
class HierarchieRelation {
  final String id;
  final String ville;
  final String
      typeMagasin; // 'Magasin Principal', 'Entrepôt de Stockage', 'Entrepôt d\'Export'
  final String enfantId;
  final String? parentId; // null si c'est une racine
  int niveau; // 0 = racine ville, 1 = premier niveau, etc.
  final DateTime createdAt;
  final DateTime updatedAt;

  HierarchieRelation({
    required this.id,
    required this.ville,
    required this.typeMagasin,
    required this.enfantId,
    this.parentId,
    required this.niveau,
    required this.createdAt,
    required this.updatedAt,
  });

  factory HierarchieRelation.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return HierarchieRelation(
      id: doc.id,
      ville: data['ville'] ?? '',
      typeMagasin: data['typeMagasin'] ?? '',
      enfantId: data['enfantId'] ?? '',
      parentId: data['parentId'],
      niveau: data['niveau'] ?? 0,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'ville': ville,
      'typeMagasin': typeMagasin,
      'enfantId': enfantId,
      'parentId': parentId,
      'niveau': niveau,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
}

/// Modèle de nœud d'arbre hiérarchique éditable
class MagasinNode {
  final String id;
  final String nom;
  final String type;
  final String ville;
  final String? parentId;
  int niveau;
  final List<String> employesIds;
  final bool isActive;
  final String? imageUrl;
  List<MagasinNode> children;

  // Propriétés pour l'édition
  bool isSelected;
  bool isDragging;
  bool canBeParent;
  String? originalParentId; // Pour annuler les modifications

  MagasinNode({
    required this.id,
    required this.nom,
    required this.type,
    required this.ville,
    this.parentId,
    required this.niveau,
    this.employesIds = const [],
    this.isActive = true,
    this.imageUrl,
    this.children = const [],
    this.isSelected = false,
    this.isDragging = false,
    this.canBeParent = false,
    this.originalParentId,
  }) {
    children = <MagasinNode>[];
    originalParentId = parentId;
  }

  factory MagasinNode.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return MagasinNode(
      id: doc.id,
      nom: data['nom'] ?? 'Sans nom',
      type: data['typeMagasin'] ?? 'Non défini',
      ville: data['ville'] ?? 'Non définie',
      employesIds: List<String>.from(data['employes'] ?? []),
      isActive: data['actif'] ?? true,
      imageUrl: data['image'],
      niveau: 0, // Sera défini par la hiérarchie
    );
  }

  void addChild(MagasinNode child) {
    children.add(child);
  }

  void removeChild(String childId) {
    children.removeWhere((child) => child.id == childId);
  }

  MagasinNode clone() {
    return MagasinNode(
      id: id,
      nom: nom,
      type: type,
      ville: ville,
      parentId: parentId,
      niveau: niveau,
      employesIds: List<String>.from(employesIds),
      isActive: isActive,
      imageUrl: imageUrl,
      originalParentId: originalParentId,
    );
  }

  /// Méthode pour mettre à jour le niveau de manière sécurisée
  void setNiveau(int nouveauNiveau) {
    niveau = nouveauNiveau;
  }

  /// Méthode pour mettre à jour le niveau et celui de tous les enfants
  void updateNiveauRecursif(int nouveauNiveau) {
    niveau = nouveauNiveau;
    for (var child in children) {
      child.updateNiveauRecursif(nouveauNiveau + 1);
    }
  }
}

/// Service pour gérer la hiérarchie éditable des magasins
class MagasinArbreService {
  static final MagasinArbreService _instance = MagasinArbreService._internal();
  factory MagasinArbreService() => _instance;
  MagasinArbreService._internal();

  final CollectionReference _magasinsCollection =
      FirebaseFirestore.instance.collection('magasins');
  final CollectionReference _hierarchieCollection =
      FirebaseFirestore.instance.collection('hierarchie_magasins');

  // Cache des données
  Map<String, Map<String, List<MagasinNode>>>?
      _hierarchieCache; // ville -> type -> nodes
  DateTime? _lastCacheUpdate;
  final Duration _cacheDuration = const Duration(minutes: 5);

  StreamSubscription<QuerySnapshot>? _magasinsListener;
  StreamSubscription<QuerySnapshot>? _hierarchieListener;

  /// Types de magasins supportés
  static const List<String> TYPES_MAGASINS = [
    'Magasin Principal',
    'Magasin Central',
    'Sous magasin',
    'Entrepôt de Stockage',
    'Entrepôt d\'Export'
  ];

  /// Types d'environnements
  static const Map<String, List<String>> ENVIRONNEMENTS = {
    'apps Gestion': ['Magasin Principal', 'Magasin Central', 'Sous magasin'],
    'Yedie': ['Entrepôt de Stockage'],
    'Commodities 2': ['Entrepôt d\'Export'],
  };

  /// Initialiser le service avec écoute temps réel
  void initialize() {
    dispose();

    _magasinsListener = _magasinsCollection.snapshots().listen((snapshot) {
      _invalidateCache();
    });

    _hierarchieListener = _hierarchieCollection.snapshots().listen((snapshot) {
      _invalidateCache();
    });
  }

  void dispose() {
    _magasinsListener?.cancel();
    _hierarchieListener?.cancel();
    _magasinsListener = null;
    _hierarchieListener = null;
  }

  void _invalidateCache() {
    _hierarchieCache = null;
    _lastCacheUpdate = null;
  }

  bool _isCacheValid() {
    if (_hierarchieCache == null || _lastCacheUpdate == null) {
      return false;
    }
    return DateTime.now().difference(_lastCacheUpdate!) < _cacheDuration;
  }

  /// Récupère la hiérarchie complète par ville et type
  Future<Map<String, Map<String, List<MagasinNode>>>>
      getHierarchieComplete() async {
    if (_isCacheValid() && _hierarchieCache != null) {
      return _hierarchieCache!;
    }

    try {
      // Récupérer tous les magasins
      QuerySnapshot magasinsSnapshot =
          await _magasinsCollection.where('actif', isEqualTo: true).get();

      // Récupérer toutes les relations hiérarchiques
      QuerySnapshot hierarchieSnapshot = await _hierarchieCollection.get();

      // Créer une map des magasins par ID
      Map<String, MagasinNode> magasinsById = {};
      for (var doc in magasinsSnapshot.docs) {
        MagasinNode node = MagasinNode.fromFirestore(doc);
        magasinsById[node.id] = node;
      }

      // Créer la structure hiérarchique
      Map<String, Map<String, List<MagasinNode>>> result = {};

      // Traiter les relations hiérarchiques
      Map<String, List<HierarchieRelation>> relationsByVilleType = {};

      for (var doc in hierarchieSnapshot.docs) {
        HierarchieRelation relation = HierarchieRelation.fromFirestore(doc);
        String key = '${relation.ville}_${relation.typeMagasin}';

        if (!relationsByVilleType.containsKey(key)) {
          relationsByVilleType[key] = [];
        }
        relationsByVilleType[key]!.add(relation);
      }

      // Construire la hiérarchie pour chaque ville/type
      for (String key in relationsByVilleType.keys) {
        List<String> parts = key.split('_');
        String ville = parts[0];
        String typeMagasin = parts.sublist(1).join('_');

        if (!result.containsKey(ville)) {
          result[ville] = {};
        }

        List<MagasinNode> nodesHierarchy = _buildHierarchyFromRelations(
            relationsByVilleType[key]!, magasinsById);

        result[ville]![typeMagasin] = nodesHierarchy;
      }

      // Ajouter les magasins sans hiérarchie (par défaut)
      await _addMagasinsSansHierarchie(result, magasinsById);

      _hierarchieCache = result;
      _lastCacheUpdate = DateTime.now();

      return result;
    } catch (e) {
      print('Erreur lors de la récupération de la hiérarchie: $e');
      throw e;
    }
  }

  /// Construit la hiérarchie à partir des relations
  /// Construit la hiérarchie à partir des relations (CORRIGÉ)
  List<MagasinNode> _buildHierarchyFromRelations(
      List<HierarchieRelation> relations,
      Map<String, MagasinNode> magasinsById) {
    // Trier les relations par niveau
    relations.sort((a, b) => a.niveau.compareTo(b.niveau));

    // Créer une map des nœuds avec leurs relations
    Map<String, MagasinNode> nodesInHierarchy = {};
    List<MagasinNode> rootNodes = [];

    for (var relation in relations) {
      MagasinNode? magasin = magasinsById[relation.enfantId];
      if (magasin != null) {
        MagasinNode nodeClone = magasin.clone();
        nodeClone
            .setNiveau(relation.niveau); // CORRIGÉ: utiliser la méthode setter

        nodesInHierarchy[relation.enfantId] = nodeClone;

        if (relation.parentId == null) {
          // C'est un nœud racine
          rootNodes.add(nodeClone);
        }
      }
    }

    // Établir les relations parent-enfant
    for (var relation in relations) {
      if (relation.parentId != null) {
        MagasinNode? parent = nodesInHierarchy[relation.parentId];
        MagasinNode? enfant = nodesInHierarchy[relation.enfantId];

        if (parent != null && enfant != null) {
          parent.addChild(enfant);
        }
      }
    }

    return rootNodes;
  }

  /// Ajoute les magasins qui n'ont pas encore de hiérarchie définie
  /// Ajoute les magasins qui n'ont pas encore de hiérarchie définie (CORRIGÉ)
  Future<void> _addMagasinsSansHierarchie(
      Map<String, Map<String, List<MagasinNode>>> result,
      Map<String, MagasinNode> magasinsById) async {
    // Récupérer tous les magasins déjà dans une hiérarchie
    Set<String> magasinsInHierarchy = {};

    for (var villeData in result.values) {
      for (var typeNodes in villeData.values) {
        _collectAllNodeIds(typeNodes, magasinsInHierarchy);
      }
    }

    // Ajouter les magasins restants par ville et type
    for (var magasin in magasinsById.values) {
      if (!magasinsInHierarchy.contains(magasin.id)) {
        if (!result.containsKey(magasin.ville)) {
          result[magasin.ville] = {};
        }

        if (!result[magasin.ville]!.containsKey(magasin.type)) {
          result[magasin.ville]![magasin.type] = [];
        }

        // Ajouter comme nœud racine par défaut
        MagasinNode nodeClone = magasin.clone();
        nodeClone.setNiveau(1); // CORRIGÉ: utiliser la méthode setter
        result[magasin.ville]![magasin.type]!.add(nodeClone);
      }
    }
  }

  /// Collecte récursivement tous les IDs de nœuds
  void _collectAllNodeIds(List<MagasinNode> nodes, Set<String> ids) {
    for (var node in nodes) {
      ids.add(node.id);
      _collectAllNodeIds(node.children, ids);
    }
  }

  /// Récupère la hiérarchie pour une ville spécifique
  Future<Map<String, List<MagasinNode>>> getHierarchieParVille(
      String ville) async {
    Map<String, Map<String, List<MagasinNode>>> hierarchieComplete =
        await getHierarchieComplete();

    return hierarchieComplete[ville] ?? {};
  }

  /// Récupère la hiérarchie pour une ville et un type spécifiques
  Future<List<MagasinNode>> getHierarchieParVilleEtType(
      String ville, String typeMagasin) async {
    Map<String, List<MagasinNode>> hierarchieVille =
        await getHierarchieParVille(ville);
    return hierarchieVille[typeMagasin] ?? [];
  }

  /// Vérifie si une hiérarchie existe pour une ville/type
  Future<bool> hierarchieExiste(String ville, String typeMagasin) async {
    try {
      QuerySnapshot snapshot = await _hierarchieCollection
          .where('ville', isEqualTo: ville)
          .where('typeMagasin', isEqualTo: typeMagasin)
          .limit(1)
          .get();

      return snapshot.docs.isNotEmpty;
    } catch (e) {
      print('Erreur lors de la vérification de hiérarchie: $e');
      return false;
    }
  }

  /// Sauvegarde une nouvelle hiérarchie ou met à jour une existante
  Future<void> sauvegarderHierarchie(String ville, String typeMagasin,
      List<MagasinNode> nodesHierarchy) async {
    try {
      // Supprimer l'ancienne hiérarchie
      await supprimerHierarchie(ville, typeMagasin);

      // Sauvegarder la nouvelle hiérarchie
      await _sauvegarderNoeudRecursif(
          nodesHierarchy, ville, typeMagasin, null, 1);

      // Invalider le cache
      _invalidateCache();
    } catch (e) {
      print('Erreur lors de la sauvegarde de hiérarchie: $e');
      throw e;
    }
  }

  /// Sauvegarde récursive des nœuds
  Future<void> _sauvegarderNoeudRecursif(List<MagasinNode> nodes, String ville,
      String typeMagasin, String? parentId, int niveau) async {
    for (var node in nodes) {
      // Créer la relation hiérarchique
      HierarchieRelation relation = HierarchieRelation(
        id: '',
        ville: ville,
        typeMagasin: typeMagasin,
        enfantId: node.id,
        parentId: parentId,
        niveau: niveau,
        createdAt: DateTime.now(),
        updatedAt: DateTime.now(),
      );

      // Sauvegarder dans Firestore
      await _hierarchieCollection.add(relation.toFirestore());

      // Sauvegarder les enfants
      if (node.children.isNotEmpty) {
        await _sauvegarderNoeudRecursif(
            node.children, ville, typeMagasin, node.id, niveau + 1);
      }
    }
  }

  /// Supprime une hiérarchie existante
  Future<void> supprimerHierarchie(String ville, String typeMagasin) async {
    try {
      QuerySnapshot snapshot = await _hierarchieCollection
          .where('ville', isEqualTo: ville)
          .where('typeMagasin', isEqualTo: typeMagasin)
          .get();

      // Supprimer tous les documents en batch
      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (var doc in snapshot.docs) {
        batch.delete(doc.reference);
      }

      await batch.commit();
    } catch (e) {
      print('Erreur lors de la suppression de hiérarchie: $e');
      throw e;
    }
  }

  /// Déplace un magasin dans la hiérarchie
  Future<void> deplacerMagasin(String ville, String typeMagasin,
      String magasinId, String? nouveauParentId) async {
    try {
      // Récupérer la relation existante
      QuerySnapshot snapshot = await _hierarchieCollection
          .where('ville', isEqualTo: ville)
          .where('typeMagasin', isEqualTo: typeMagasin)
          .where('enfantId', isEqualTo: magasinId)
          .limit(1)
          .get();

      if (snapshot.docs.isNotEmpty) {
        DocumentSnapshot doc = snapshot.docs.first;

        // Calculer le nouveau niveau
        int nouveauNiveau = 1;
        if (nouveauParentId != null) {
          // Récupérer le niveau du parent
          QuerySnapshot parentSnapshot = await _hierarchieCollection
              .where('ville', isEqualTo: ville)
              .where('typeMagasin', isEqualTo: typeMagasin)
              .where('enfantId', isEqualTo: nouveauParentId)
              .limit(1)
              .get();

          if (parentSnapshot.docs.isNotEmpty) {
            Map<String, dynamic> parentData =
                parentSnapshot.docs.first.data() as Map<String, dynamic>;
            nouveauNiveau = (parentData['niveau'] ?? 0) + 1;
          }
        }

        // Mettre à jour la relation
        await doc.reference.update({
          'parentId': nouveauParentId,
          'niveau': nouveauNiveau,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Mettre à jour tous les descendants
        await _mettreAJourNiveauxDescendants(
            ville, typeMagasin, magasinId, nouveauNiveau);

        _invalidateCache();
      }
    } catch (e) {
      print('Erreur lors du déplacement de magasin: $e');
      throw e;
    }
  }

  /// Met à jour les niveaux des descendants après un déplacement
  Future<void> _mettreAJourNiveauxDescendants(String ville, String typeMagasin,
      String parentId, int parentNiveau) async {
    try {
      // Récupérer tous les enfants directs
      QuerySnapshot snapshot = await _hierarchieCollection
          .where('ville', isEqualTo: ville)
          .where('typeMagasin', isEqualTo: typeMagasin)
          .where('parentId', isEqualTo: parentId)
          .get();

      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String enfantId = data['enfantId'];
        int nouveauNiveau = parentNiveau + 1;

        // Mettre à jour le niveau de l'enfant
        batch.update(doc.reference, {
          'niveau': nouveauNiveau,
          'updatedAt': FieldValue.serverTimestamp(),
        });

        // Récursivement mettre à jour les descendants
        await _mettreAJourNiveauxDescendants(
            ville, typeMagasin, enfantId, nouveauNiveau);
      }

      await batch.commit();
    } catch (e) {
      print('Erreur lors de la mise à jour des niveaux descendants: $e');
    }
  }

  /// Récupère la liste des villes avec magasins
  Future<List<String>> getVillesAvecMagasins() async {
    try {
      QuerySnapshot snapshot =
          await _magasinsCollection.where('actif', isEqualTo: true).get();

      Set<String> villes = {};
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String ville = data['ville'] ?? '';
        if (ville.isNotEmpty) {
          villes.add(ville);
        }
      }

      List<String> villesList = villes.toList();
      villesList.sort();
      return villesList;
    } catch (e) {
      print('Erreur lors de la récupération des villes: $e');
      throw e;
    }
  }

  /// Récupère les types de magasins disponibles pour une ville
  Future<List<String>> getTypesMagasinsParVille(String ville) async {
    try {
      QuerySnapshot snapshot = await _magasinsCollection
          .where('actif', isEqualTo: true)
          .where('ville', isEqualTo: ville)
          .get();

      Set<String> types = {};
      for (var doc in snapshot.docs) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        String type = data['typeMagasin'] ?? '';
        if (type.isNotEmpty && TYPES_MAGASINS.contains(type)) {
          types.add(type);
        }
      }

      return types.toList();
    } catch (e) {
      print('Erreur lors de la récupération des types: $e');
      throw e;
    }
  }

  /// Valide qu'un déplacement est autorisé
  bool validerDeplacement(MagasinNode source, MagasinNode? cible) {
    // Ne peut pas se déplacer sur soi-même
    if (cible != null && source.id == cible.id) {
      return false;
    }

    // Ne peut pas devenir enfant de ses propres descendants
    if (cible != null && _estDescendant(source, cible.id)) {
      return false;
    }

    return true;
  }

  /// Vérifie si un nœud est descendant d'un autre
  bool _estDescendant(MagasinNode parent, String descendantId) {
    for (var child in parent.children) {
      if (child.id == descendantId) {
        return true;
      }
      if (_estDescendant(child, descendantId)) {
        return true;
      }
    }
    return false;
  }

  /// Récupère les statistiques de hiérarchie pour une ville
  Future<Map<String, dynamic>> getStatistiquesHierarchie(String ville) async {
    try {
      Map<String, List<MagasinNode>> hierarchieVille =
          await getHierarchieParVille(ville);

      Map<String, dynamic> stats = {
        'ville': ville,
        'types_configures': hierarchieVille.keys.length,
        'types_disponibles': (await getTypesMagasinsParVille(ville)).length,
        'details_par_type': {},
        'total_magasins': 0,
      };

      for (String type in hierarchieVille.keys) {
        List<MagasinNode> nodes = hierarchieVille[type]!;
        int totalMagasins = _compterTousLesNoeuds(nodes);

        stats['details_par_type'][type] = {
          'racines': nodes.length,
          'total_magasins': totalMagasins,
          'profondeur_max': _calculerProfondeurMax(nodes),
        };

        stats['total_magasins'] += totalMagasins;
      }

      return stats;
    } catch (e) {
      print('Erreur lors du calcul des statistiques: $e');
      throw e;
    }
  }

  /// Compte tous les nœuds dans une liste (récursif)
  int _compterTousLesNoeuds(List<MagasinNode> nodes) {
    int count = nodes.length;
    for (var node in nodes) {
      count += _compterTousLesNoeuds(node.children);
    }
    return count;
  }

  /// Calcule la profondeur maximale d'un arbre
  int _calculerProfondeurMax(List<MagasinNode> nodes) {
    if (nodes.isEmpty) return 0;

    int maxProfondeur = 1;
    for (var node in nodes) {
      int profondeurEnfant = 1 + _calculerProfondeurMax(node.children);
      if (profondeurEnfant > maxProfondeur) {
        maxProfondeur = profondeurEnfant;
      }
    }

    return maxProfondeur;
  }
}
