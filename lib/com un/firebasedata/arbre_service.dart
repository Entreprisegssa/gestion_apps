import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';

/// Modèle de données pour un nœud d'arbre de magasin
class MagasinNode {
  final String id;
  final String nom;
  final String type; // 'Principal', 'Général', 'Secondaire', 'Sous Magasin'
  final String ville;
  final String? parentId; // ID du magasin parent (null si c'est un magasin racine)
  final int niveau; // Niveau hiérarchique: 0 pour Principal, 1 pour Général, etc.
  final List<String> employesIds;
  final bool isActive;
  final String? imageUrl;
  final List<MagasinNode> children; // Sous-magasins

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
  });

  /// Conversion d'un document Firestore en MagasinNode
  factory MagasinNode.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    
    // Déterminer le niveau en fonction du type
    int niveau = 0;
    switch (data['typeMagasin']?.toString().toLowerCase() ?? '') {
      case 'principal':
        niveau = 0;
        break;
      case 'général':
        niveau = 1;
        break;
      case 'secondaire':
        niveau = 2;
        break;
      case 'sous magasin':
        niveau = 3;
        break;
      default:
        niveau = 4; // Pour tout autre type
    }

    return MagasinNode(
      id: doc.id,
      nom: data['nom'] ?? 'Sans nom',
      type: data['typeMagasin'] ?? 'Non défini',
      ville: data['ville'] ?? 'Non définie',
      parentId: data['parentId'],
      niveau: niveau,
      employesIds: List<String>.from(data['employes'] ?? []),
      isActive: data['actif'] ?? true,
      imageUrl: data['image'],
      children: [], // Initialement vide, sera rempli par le service
    );
  }

  /// Récupère le nombre total d'employés, y compris ceux des sous-magasins
  int get totalEmployes {
    int total = employesIds.length;
    for (var child in children) {
      total += child.totalEmployes;
    }
    return total;
  }

  /// Ajoute un enfant au nœud
  void addChild(MagasinNode child) {
    children.add(child);
  }
  
  /// Vérifie si ce magasin est dans le chemin hiérarchique du magasin spécifié
  bool isInHierarchyPathOf(String magasinId) {
    if (id == magasinId) return true;
    
    for (var child in children) {
      if (child.isInHierarchyPathOf(magasinId)) {
        return true;
      }
    }
    
    return false;
  }
  
  /// Clone le nœud (sans les enfants)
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
    );
  }
}/// Service pour construire et gérer la hiérarchie des magasins
class MagasinArbreService {
  // Singleton pattern
  static final MagasinArbreService _instance = MagasinArbreService._internal();
  factory MagasinArbreService() => _instance;
  MagasinArbreService._internal();

  // Référence à la collection magasins
  final CollectionReference _magasinsCollection =
      FirebaseFirestore.instance.collection('magasins');
      
  // Cache des données
  Map<String, List<MagasinNode>>? _hierarchieCache;
  DateTime? _lastCacheUpdate;
  final Duration _cacheDuration = const Duration(minutes: 5); // Cache valide 5 minutes
  
  // Écouteurs des mises à jour
  StreamSubscription<QuerySnapshot>? _magasinsListener;
  
  /// Initialiser le service avec une écoute en temps réel
  void initialize() {
    // Arrêter l'écoute existante si présente
    dispose();
    
    // Démarrer une nouvelle écoute pour les mises à jour de magasins
    _magasinsListener = _magasinsCollection.snapshots().listen((snapshot) {
      // Invalider le cache lorsque des changements sont détectés
      _invalidateCache();
    });
  }
  
  /// Arrêter l'écoute des mises à jour et nettoyer les ressources
  void dispose() {
    _magasinsListener?.cancel();
    _magasinsListener = null;
  }
  
  /// Invalider le cache des données
  void _invalidateCache() {
    _hierarchieCache = null;
    _lastCacheUpdate = null;
  }
  
  /// Vérifier si le cache est encore valide
  bool _isCacheValid() {
    if (_hierarchieCache == null || _lastCacheUpdate == null) {
      return false;
    }
    
    return DateTime.now().difference(_lastCacheUpdate!) < _cacheDuration;
  }

  /// Récupère l'arbre hiérarchique des magasins par ville (avec cache)
  Future<Map<String, List<MagasinNode>>> getMagasinsHierarchieParVille() async {
    // Vérifier si le cache est valide et le retourner si c'est le cas
    if (_isCacheValid() && _hierarchieCache != null) {
      return _hierarchieCache!;
    }
    
    try {
      // Récupérer tous les magasins
      QuerySnapshot snapshot = await _magasinsCollection.get();
      
      // Convertir les documents en MagasinNode
      List<MagasinNode> allNodes = snapshot.docs
          .map((doc) => MagasinNode.fromFirestore(doc))
          .toList();

      // Organiser par ville d'abord
      Map<String, List<MagasinNode>> magasinsByVille = {};
      
      // Regrouper les magasins par ville
      for (var node in allNodes) {
        if (!magasinsByVille.containsKey(node.ville)) {
          magasinsByVille[node.ville] = [];
        }
        magasinsByVille[node.ville]!.add(node);
      }

      // Pour chaque ville, construire la hiérarchie des magasins
      Map<String, List<MagasinNode>> hierarchieParVille = {};
      
      magasinsByVille.forEach((ville, nodes) {
        // Trouver les nœuds racines (sans parent ou avec parentId non présent dans la liste)
        List<MagasinNode> rootNodes = nodes.where((node) => 
          node.parentId == null || 
          !nodes.any((potential) => potential.id == node.parentId)
        ).toList();
        
        // Trier les nœuds racines par niveau et par nom
        rootNodes.sort((a, b) {
          if (a.niveau != b.niveau) {
            return a.niveau.compareTo(b.niveau);
          }
          return a.nom.compareTo(b.nom);
        });
        
        // Pour chaque nœud racine, construire son sous-arbre
        for (var rootNode in rootNodes) {
          _buildSubtree(rootNode, nodes);
        }
        
        hierarchieParVille[ville] = rootNodes;
      });
      
      // Mettre à jour le cache
      _hierarchieCache = hierarchieParVille;
      _lastCacheUpdate = DateTime.now();

      return hierarchieParVille;
    } catch (e) {
      print('Erreur lors de la récupération de la hiérarchie des magasins: $e');
      
      // En cas d'erreur, retourner le cache même s'il est expiré (meilleur que rien)
      if (_hierarchieCache != null) {
        return _hierarchieCache!;
      }
      
      throw e;
    }
  }

  /// Construit l'arbre hiérarchique pour un magasin spécifique
  void _buildSubtree(MagasinNode parent, List<MagasinNode> allNodes) {
    // Trouver tous les enfants de ce parent
    List<MagasinNode> children = allNodes
        .where((node) => node.parentId == parent.id)
        .toList();
    
    // Trier les enfants par niveau puis par nom
    children.sort((a, b) {
      if (a.niveau != b.niveau) {
        return a.niveau.compareTo(b.niveau);
      }
      return a.nom.compareTo(b.nom);
    });
    
    // Pour chaque enfant, construire son sous-arbre
    for (var child in children) {
      parent.addChild(child);
      _buildSubtree(child, allNodes);
    }
  }/// Récupère l'arbre hiérarchique pour une ville spécifique
  Future<List<MagasinNode>> getMagasinsHierarchieParVilleSpecifique(String ville) async {
    Map<String, List<MagasinNode>> hierarchie = await getMagasinsHierarchieParVille();
    return hierarchie[ville] ?? [];
  }

  /// Récupère tous les magasins enfants (récursivement) d'un magasin spécifié
  List<MagasinNode> getAllChildren(MagasinNode node) {
    List<MagasinNode> result = [];
    
    for (var child in node.children) {
      result.add(child);
      result.addAll(getAllChildren(child));
    }
    
    return result;
  }

  /// Trouve un magasin par son ID dans l'arbre hiérarchique
  Future<MagasinNode?> findMagasinById(String magasinId) async {
    try {
      // Récupérer d'abord la hiérarchie complète
      Map<String, List<MagasinNode>> hierarchie = await getMagasinsHierarchieParVille();
      
      // Chercher dans toutes les villes
      for (var ville in hierarchie.keys) {
        List<MagasinNode> rootNodes = hierarchie[ville] ?? [];
        
        // Recherche récursive dans l'arbre
        MagasinNode? result = _findNodeById(rootNodes, magasinId);
        if (result != null) {
          return result;
        }
      }
      
      // Si non trouvé dans la hiérarchie, tenter une recherche directe dans Firestore
      DocumentSnapshot doc = await _magasinsCollection.doc(magasinId).get();
      if (doc.exists) {
        return MagasinNode.fromFirestore(doc);
      }
      
      return null; // Non trouvé
    } catch (e) {
      print('Erreur lors de la recherche du magasin par ID: $e');
      throw e;
    }
  }
  
  /// Recherche récursive d'un nœud par ID
  MagasinNode? _findNodeById(List<MagasinNode> nodes, String magasinId) {
    for (var node in nodes) {
      if (node.id == magasinId) {
        return node;
      }
      
      // Rechercher dans les enfants
      MagasinNode? childResult = _findNodeById(node.children, magasinId);
      if (childResult != null) {
        return childResult;
      }
    }
    
    return null; // Non trouvé
  }

  /// Récupère le chemin hiérarchique complet pour un magasin donné
  Future<List<MagasinNode>> getHierarchyPath(String magasinId) async {
    try {
      // Essayer d'abord de trouver le chemin dans la hiérarchie en mémoire
      Map<String, List<MagasinNode>> hierarchie = await getMagasinsHierarchieParVille();
      
      for (var ville in hierarchie.keys) {
        List<MagasinNode> rootNodes = hierarchie[ville] ?? [];
        List<MagasinNode> path = [];
        
        if (_findPathToNode(rootNodes, magasinId, path)) {
          // Inverser le chemin pour avoir le chemin de haut en bas
          return path.reversed.toList();
        }
      }
      
      // Si le chemin n'est pas trouvé avec l'approche hiérarchique,
      // utiliser l'approche originale en remontant depuis le nœud cible
      List<MagasinNode> path = [];
      
      // Récupérer le magasin initial
      DocumentSnapshot magasinDoc = await _magasinsCollection.doc(magasinId).get();
      
      if (!magasinDoc.exists) {
        throw Exception('Magasin non trouvé');
      }
      
      MagasinNode currentNode = MagasinNode.fromFirestore(magasinDoc);
      path.add(currentNode);
      
      // Remonter la hiérarchie jusqu'à atteindre un nœud racine
      String? parentId = currentNode.parentId;
      
      while (parentId != null) {
        DocumentSnapshot parentDoc = await _magasinsCollection.doc(parentId).get();
        
        if (!parentDoc.exists) {
          break; // Parent non trouvé, arrêter la boucle
        }
        
        MagasinNode parentNode = MagasinNode.fromFirestore(parentDoc);
        path.insert(0, parentNode); // Insérer au début pour avoir le chemin de haut en bas
        
        parentId = parentNode.parentId;
      }
      
      return path;
    } catch (e) {
      print('Erreur lors de la récupération du chemin hiérarchique: $e');
      throw e;
    }
  }
  
  /// Recherche récursive du chemin vers un nœud spécifique
  bool _findPathToNode(List<MagasinNode> nodes, String targetId, List<MagasinNode> path) {
    for (var node in nodes) {
      // Ajouter le nœud actuel au chemin
      path.add(node);
      
      // Vérifier si c'est le nœud cible
      if (node.id == targetId) {
        return true;
      }
      
      // Rechercher dans les enfants
      if (_findPathToNode(node.children, targetId, path)) {
        return true;
      }
      
      // Si on arrive ici, le nœud cible n'est pas dans ce sous-arbre, retirer le nœud actuel du chemin
      path.removeLast();
    }
    
    return false;
  }

  /// Vérifie si un transfert est possible entre deux magasins
  /// Un transfert est possible si les magasins sont liés hiérarchiquement ou ont un ancêtre commun
  Future<bool> isTransferPossible(String sourceMagasinId, String targetMagasinId) async {
    try {
      // Cas trivial: même magasin
      if (sourceMagasinId == targetMagasinId) {
        return true;
      }
      
      // Obtenir les chemins hiérarchiques des deux magasins
      List<MagasinNode> sourcePath = await getHierarchyPath(sourceMagasinId);
      List<MagasinNode> targetPath = await getHierarchyPath(targetMagasinId);
      
      // 1. Vérifier si la source est un ancêtre de la cible
      for (var node in targetPath) {
        if (node.id == sourceMagasinId) {
          return true;
        }
      }
      
      // 2. Vérifier si la cible est un ancêtre de la source
      for (var node in sourcePath) {
        if (node.id == targetMagasinId) {
          return true;
        }
      }
      
      // 3. Vérifier s'ils ont un ancêtre commun (même branche)
      if (sourcePath.isNotEmpty && targetPath.isNotEmpty) {
        // Vérifier s'ils ont la même racine
        if (sourcePath.first.id == targetPath.first.id) {
          return true;
        }
        
        // Vérifier le niveau de relation en cherchant un ancêtre commun le plus proche
        int minLength = sourcePath.length < targetPath.length ? sourcePath.length : targetPath.length;
        
        for (int i = 0; i < minLength; i++) {
          if (sourcePath[i].id == targetPath[i].id) {
            // Ancêtre commun trouvé, vérifier les politiques de transfert en fonction du niveau
            int relationLevel = i;
            
            // Logique personnalisable: par exemple, autoriser les transferts jusqu'à 2 niveaux de séparation
            if (relationLevel <= 2) {
              return true;
            }
          } else {
            break; // Divergence dans la hiérarchie
          }
        }
      }
      
      // 4. Vérifier les règles spécifiques aux types de magasins
      // Par exemple, autoriser les transferts entre tous les magasins de même type
      if (sourcePath.isNotEmpty && targetPath.isNotEmpty) {
        MagasinNode sourceNode = sourcePath.last;
        MagasinNode targetNode = targetPath.last;
        
        // Exemple: Les magasins principaux peuvent toujours transférer entre eux
        if (sourceNode.type.toLowerCase() == 'principal' && 
            targetNode.type.toLowerCase() == 'principal') {
          return true;
        }
      }
      
      return false; // Aucune relation hiérarchique trouvée
    } catch (e) {
      print('Erreur lors de la vérification de possibilité de transfert: $e');
      return false;
    }
  }/// Récupère les magasins disponibles pour un transfert à partir d'un magasin source
  Future<List<MagasinNode>> getMagasinsForTransfer(String sourceMagasinId) async {
    try {
      // Récupérer le magasin source
      MagasinNode? sourceNode = await findMagasinById(sourceMagasinId);
      
      if (sourceNode == null) {
        throw Exception('Magasin source non trouvé');
      }
      
      // Récupérer tous les magasins de la même ville
      List<MagasinNode> magasinsInVille = await getMagasinsHierarchieParVilleSpecifique(sourceNode.ville);
      
      // Aplatir l'arbre pour avoir une liste de tous les magasins
      List<MagasinNode> allMagasins = [];
      
      for (var rootNode in magasinsInVille) {
        allMagasins.add(rootNode);
        allMagasins.addAll(getAllChildren(rootNode));
      }
      
      // Filtrer les magasins selon les critères de transfert
      List<MagasinNode> transferableMagasins = [];
      
      for (var magasin in allMagasins) {
        // Ne pas inclure le magasin source
        if (magasin.id == sourceMagasinId) continue;
        
        // Vérifier si le magasin est actif
        if (!magasin.isActive) continue;
        
        // Vérifier si le transfert est possible selon les règles hiérarchiques
        bool transferPossible = await isTransferPossible(sourceMagasinId, magasin.id);
        
        if (transferPossible) {
          transferableMagasins.add(magasin);
        }
      }
      
      // Trier les magasins par niveau puis par nom
      transferableMagasins.sort((a, b) {
        if (a.niveau != b.niveau) {
          return a.niveau.compareTo(b.niveau);
        }
        return a.nom.compareTo(b.nom);
      });
      
      return transferableMagasins;
    } catch (e) {
      print('Erreur lors de la récupération des magasins disponibles pour transfert: $e');
      throw e;
    }
  }
  
  /// Récupère les statistiques pour chaque niveau hiérarchique dans une ville
  Future<Map<String, dynamic>> getStatistiquesParNiveauEtVille(String ville) async {
    try {
      List<MagasinNode> magasins = await getMagasinsHierarchieParVilleSpecifique(ville);
      
      // Initialiser les compteurs
      Map<String, int> nombreParType = {
        'principal': 0,
        'général': 0,
        'secondaire': 0,
        'sous magasin': 0,
        'autre': 0,
      };
      
      Map<String, int> employesParType = {
        'principal': 0,
        'général': 0,
        'secondaire': 0,
        'sous magasin': 0,
        'autre': 0,
      };
      
      // Fonction récursive pour compter les statistiques
      void countStats(MagasinNode node) {
        String typeKey = node.type.toLowerCase();
        if (!nombreParType.containsKey(typeKey)) {
          typeKey = 'autre';
        }
        
        // Incrémenter le compteur pour ce type
        nombreParType[typeKey] = (nombreParType[typeKey] ?? 0) + 1;
        
        // Ajouter le nombre d'employés
        employesParType[typeKey] = (employesParType[typeKey] ?? 0) + node.employesIds.length;
        
        // Récursion sur les enfants
        for (var child in node.children) {
          countStats(child);
        }
      }
      
      // Analyser tous les magasins racines
      for (var rootNode in magasins) {
        countStats(rootNode);
      }
      
      // Calculer les totaux
      int totalMagasins = nombreParType.values.fold(0, (sum, count) => sum + count);
      int totalEmployes = employesParType.values.fold(0, (sum, count) => sum + count);
      
      // Retourner les statistiques
      return {
        'ville': ville,
        'total_magasins': totalMagasins,
        'total_employes': totalEmployes,
        'magasins_par_type': nombreParType,
        'employes_par_type': employesParType,
        'date_statistiques': DateTime.now(),
      };
    } catch (e) {
      print('Erreur lors de la récupération des statistiques: $e');
      throw e;
    }
  }
  
  /// Récupère les statistiques globales pour toutes les villes
  Future<Map<String, dynamic>> getStatistiquesGlobales() async {
    try {
      Map<String, List<MagasinNode>> hierarchie = await getMagasinsHierarchieParVille();
      
      // Statistiques par ville
      Map<String, Map<String, dynamic>> statsParVille = {};
      
      // Total global
      int totalMagasins = 0;
      int totalEmployes = 0;
      Map<String, int> totalMagasinsParType = {
        'principal': 0,
        'général': 0,
        'secondaire': 0,
        'sous magasin': 0,
        'autre': 0,
      };
      
      // Récupérer les stats pour chaque ville
      for (var ville in hierarchie.keys) {
        Map<String, dynamic> villeStats = await getStatistiquesParNiveauEtVille(ville);
        statsParVille[ville] = villeStats;
        
        // Ajouter aux totaux globaux
        totalMagasins += villeStats['total_magasins'] as int;
        totalEmployes += villeStats['total_employes'] as int;
        
        // Ajouter les totaux par type
        Map<String, int> magasinsParType = villeStats['magasins_par_type'] as Map<String, int>;
        magasinsParType.forEach((type, count) {
          totalMagasinsParType[type] = (totalMagasinsParType[type] ?? 0) + count;
        });
      }
      
      return {
        'total_magasins': totalMagasins,
        'total_employes': totalEmployes,
        'magasins_par_type': totalMagasinsParType,
        'statistiques_par_ville': statsParVille,
        'nombre_villes': hierarchie.keys.length,
        'date_statistiques': DateTime.now(),
      };
    } catch (e) {
      print('Erreur lors de la récupération des statistiques globales: $e');
      throw e;
    }
  }
  
  /// Crée un nouveau magasin en respectant la hiérarchie
  Future<String> createMagasin(Map<String, dynamic> magasinData, {String? parentId}) async {
    try {
      // Vérifier et compléter les données
      if (!magasinData.containsKey('nom') || magasinData['nom'] == null || magasinData['nom'].toString().trim().isEmpty) {
        throw Exception('Le nom du magasin est requis');
      }
      
      if (!magasinData.containsKey('ville') || magasinData['ville'] == null || magasinData['ville'].toString().trim().isEmpty) {
        throw Exception('La ville du magasin est requise');
      }
      
      // Déterminer le type et le niveau en fonction du parent
      if (parentId != null) {
        DocumentSnapshot parentDoc = await _magasinsCollection.doc(parentId).get();
        
        if (!parentDoc.exists) {
          throw Exception('Magasin parent non trouvé');
        }
        
        Map<String, dynamic> parentData = parentDoc.data() as Map<String, dynamic>;
        String parentType = parentData['typeMagasin']?.toString().toLowerCase() ?? '';
        
        // Définir le type du nouveau magasin en fonction du parent
        String newType;
        switch (parentType) {
          case 'principal':
            newType = 'Général';
            break;
          case 'général':
            newType = 'Secondaire';
            break;
          case 'secondaire':
            newType = 'Sous Magasin';
            break;
          default:
            newType = 'Sous Magasin'; // Par défaut
        }
        
        // Ajouter ou remplacer le type
        magasinData['typeMagasin'] = newType;
        magasinData['parentId'] = parentId;
      } else {
        // Sans parent, c'est un magasin principal par défaut
        if (!magasinData.containsKey('typeMagasin') || magasinData['typeMagasin'] == null) {
          magasinData['typeMagasin'] = 'Principal';
        }
      }
      
      // Compléter les données
      Map<String, dynamic> finalData = {
        ...magasinData,
        'actif': magasinData['actif'] ?? true,
        'employes': magasinData['employes'] ?? [],
        'nombreEmployes': magasinData['employes']?.length ?? 0,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      // Créer le document
      DocumentReference docRef = await _magasinsCollection.add(finalData);
      
      // Invalider le cache
      _invalidateCache();
      
      return docRef.id;
    } catch (e) {
      print('Erreur lors de la création du magasin: $e');
      throw e;
    }
  }
  
  /// Met à jour la hiérarchie d'un magasin (changement de parent)
  Future<void> updateMagasinHierarchy(String magasinId, String? newParentId) async {
    try {
      // Vérifier que le magasin existe
      DocumentSnapshot magasinDoc = await _magasinsCollection.doc(magasinId).get();
      
      if (!magasinDoc.exists) {
        throw Exception('Magasin non trouvé');
      }
      
      Map<String, dynamic> updateData = {
        'parentId': newParentId,
        'updatedAt': FieldValue.serverTimestamp(),
      };
      
      // Si le parent change, mettre à jour le type en conséquence
      if (newParentId != null) {
        DocumentSnapshot parentDoc = await _magasinsCollection.doc(newParentId).get();
        
        if (!parentDoc.exists) {
          throw Exception('Nouveau parent non trouvé');
        }
        
        Map<String, dynamic> parentData = parentDoc.data() as Map<String, dynamic>;
        String parentType = parentData['typeMagasin']?.toString().toLowerCase() ?? '';
        
        // Définir le type du magasin en fonction du parent
        String newType;
        switch (parentType) {
          case 'principal':
            newType = 'Général';
            break;
          case 'général':
            newType = 'Secondaire';
            break;
          case 'secondaire':
            newType = 'Sous Magasin';
            break;
          default:
            newType = 'Sous Magasin'; // Par défaut
        }
        
        updateData['typeMagasin'] = newType;
      } else {
        // Sans parent, c'est un magasin principal
        updateData['typeMagasin'] = 'Principal';
      }
      
      // Mettre à jour le document
      await _magasinsCollection.doc(magasinId).update(updateData);
      
      // Invalider le cache
      _invalidateCache();
    } catch (e) {
      print('Erreur lors de la mise à jour de la hiérarchie du magasin: $e');
      throw e;
    }
  }
  
  /// Exporte la hiérarchie des magasins au format JSON
  Map<String, dynamic> exportHierarchieToJson(List<MagasinNode> nodes) {
    List<Map<String, dynamic>> convertedNodes = [];
    
    for (var node in nodes) {
      Map<String, dynamic> nodeMap = {
        'id': node.id,
        'nom': node.nom,
        'type': node.type,
        'ville': node.ville,
        'niveau': node.niveau,
        'nombreEmployes': node.employesIds.length,
        'isActive': node.isActive,
        'children': exportHierarchieToJson(node.children)['nodes'],
      };
      
      convertedNodes.add(nodeMap);
    }
    
    return {
      'nodes': convertedNodes,
      'count': nodes.length,
      'timestamp': DateTime.now().toIso8601String(),
    };
  }
}