// ==========================================
// CONTRÔLEUR POUR FORMULAIRE SIMPLE D'ARBRE - CORRIGÉ
// ==========================================

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/new_arbre_service.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/arbre/class_arbre.dart';

/// Contrôleur pour gérer le formulaire simple d'arbre
class FormulaireArbreSimpleController extends ChangeNotifier {
  final MagasinArbreService _arbreService = MagasinArbreService();
  
  // État actuel du formulaire
  FormulaireArbreSimpleState _state;
  
  // Contrôleurs de champs de texte
  final Map<String, TextEditingController> _textControllers = {};

  FormulaireArbreSimpleController({
    required String ville,
    required String typeMagasin,
    required Color couleurPrincipale,
  }) : _state = FormulaireArbreSimpleState(
          ville: ville,
          typeMagasin: typeMagasin,
          couleurPrincipale: couleurPrincipale,
        );

  // Getters
  FormulaireArbreSimpleState get state => _state;
  
  /// Obtient le contrôleur de texte pour un champ
  TextEditingController getTextController(String champId) {
    if (!_textControllers.containsKey(champId)) {
      _textControllers[champId] = TextEditingController();
    }
    return _textControllers[champId]!;
  }

  /// Initialise le formulaire
  Future<void> initialiser() async {
    _state.isLoading = true;
    notifyListeners();
    
    try {
      // Charger tous les magasins disponibles pour ce type
      List<MagasinNode> magasins = await _chargerMagasinsDisponibles();
      
      // Charger la hiérarchie existante si elle existe
      bool hierarchieExiste = await _arbreService
          .hierarchieExiste(_state.ville, _state.typeMagasin);
      
      _state.magasinsDisponibles = magasins;
      _state.isLoading = false;
      
      if (hierarchieExiste) {
        await _chargerHierarchieExistante();
      }
      
      notifyListeners();
      
    } catch (e) {
      _state.isLoading = false;
      _state.erreurGlobale = 'Erreur lors du chargement: $e';
      notifyListeners();
    }
  }

  /// Charge les magasins disponibles
  Future<List<MagasinNode>> _chargerMagasinsDisponibles() async {
    // Obtenir tous les magasins de la ville pour tous les types compatibles
    List<String> typesCompatibles = _getTypesCompatibles(_state.typeMagasin);
    List<MagasinNode> tousMagasins = [];
    
    for (String type in typesCompatibles) {
      List<MagasinNode> magasinsType = await _arbreService
          .getHierarchieParVilleEtType(_state.ville, type);
      
      // Aplatir la hiérarchie pour obtenir tous les magasins
      List<MagasinNode> magasinsAplatis = [];
      _aplatirHierarchie(magasinsType, magasinsAplatis);
      tousMagasins.addAll(magasinsAplatis);
    }
    
    return tousMagasins;
  }

  /// Obtient les types de magasins compatibles
  List<String> _getTypesCompatibles(String typePrincipal) {
    // Pour l'environnement apps Gestion, on peut mélanger tous les types
    if (['Magasin Principal', 'Magasin Central', 'Sous magasin'].contains(typePrincipal)) {
      return ['Magasin Principal', 'Magasin Central', 'Sous magasin'];
    }
    
    // Pour les autres environnements, un seul type
    return [typePrincipal];
  }

  /// Aplatit une hiérarchie en liste simple
  void _aplatirHierarchie(List<MagasinNode> hierarchie, List<MagasinNode> resultat) {
    for (var noeud in hierarchie) {
      resultat.add(noeud);
      if (noeud.children.isNotEmpty) {
        _aplatirHierarchie(noeud.children, resultat);
      }
    }
  }

  /// Charge une hiérarchie existante dans le formulaire
  Future<void> _chargerHierarchieExistante() async {
    try {
      List<MagasinNode> hierarchie = await _arbreService
          .getHierarchieParVilleEtType(_state.ville, _state.typeMagasin);
      
      if (hierarchie.isNotEmpty) {
        _convertirHierarchieEnFormulaire(hierarchie);
      }
    } catch (e) {
      print('Erreur chargement hiérarchie: $e');
    }
  }

  /// Convertit une hiérarchie existante en données de formulaire
  void _convertirHierarchieEnFormulaire(List<MagasinNode> hierarchie) {
    // Vider les niveaux existants
    _state.niveaux.clear();
    
    // Créer les niveaux basés sur la hiérarchie
    Map<int, List<MagasinNode>> noeudsParNiveau = {};
    _organiserParNiveau(hierarchie, noeudsParNiveau, 0);
    
    // Créer les niveaux de formulaire
    for (int niveau in noeudsParNiveau.keys.toList()..sort()) {
      var niveauFormulaire = NiveauFormulaire(
        numero: niveau,
        titre: niveau == 0 ? "Niveau Racine" : "Niveau $niveau",
        couleur: _state.couleurPrincipale.withOpacity(0.8 - (niveau * 0.1)),
      );
      
      // Ajouter les branches pour ce niveau
      for (var noeud in noeudsParNiveau[niveau]!) {
        var branche = ChampBrancheFormulaire(
          id: '${niveau}_${noeud.id}',
          nom: noeud.nom,
          magasinSelectionneId: noeud.id,
          niveau: niveau,
          isNouvelle: false,
        );
        
        // Définir le parent si ce n'est pas une racine
        if (niveau > 0) {
          branche.parentId = _trouverParentId(noeud, noeudsParNiveau, niveau - 1);
        }
        
        niveauFormulaire.branches.add(branche);
        
        // Créer le contrôleur de texte
        var controller = getTextController(branche.id);
        controller.text = branche.nom;
      }
      
      _state.niveaux.add(niveauFormulaire);
    }
  }

  /// Organise les nœuds par niveau
  void _organiserParNiveau(List<MagasinNode> noeuds, Map<int, List<MagasinNode>> resultat, int niveau) {
    for (var noeud in noeuds) {
      if (!resultat.containsKey(niveau)) {
        resultat[niveau] = [];
      }
      resultat[niveau]!.add(noeud);
      
      if (noeud.children.isNotEmpty) {
        _organiserParNiveau(noeud.children, resultat, niveau + 1);
      }
    }
  }

  /// Trouve l'ID du parent d'un nœud
  String? _trouverParentId(MagasinNode noeud, Map<int, List<MagasinNode>> noeudsParNiveau, int niveauParent) {
    // Pour l'instant, retourner null car la logique de parent est complexe
    // Dans un vrai cas, il faudrait parcourir la hiérarchie originale
    return null;
  }

  /// Ajoute un nouveau niveau au formulaire
  void ajouterNiveau() {
    if (_state.niveaux.length < _state.niveauMaximum) {
      _state.ajouterNiveau();
      notifyListeners();
    }
  }

  /// Supprime un niveau
  void supprimerNiveau(int numeroNiveau) {
    if (numeroNiveau > 0) { // Ne pas supprimer la racine
      _state.supprimerNiveau(numeroNiveau);
      notifyListeners();
    }
  }

  /// Ajoute une branche à un niveau - CORRIGÉ
  void ajouterBranche(int numeroNiveau) {
    var niveau = _state.getNiveau(numeroNiveau);
    if (niveau != null) {
      niveau.ajouterBranche();
      _state.hasChanges = true;
      notifyListeners();
    }
  }

  /// Supprime une branche - CORRIGÉ
  void supprimerBranche(int numeroNiveau, String brancheId) {
    var niveau = _state.getNiveau(numeroNiveau);
    if (niveau != null) {
      niveau.supprimerBranche(brancheId);
      _state.hasChanges = true;
      
      // Supprimer le contrôleur de texte
      _textControllers[brancheId]?.dispose();
      _textControllers.remove(brancheId);
      
      notifyListeners();
    }
  }

  /// Met à jour le nom d'une branche - CORRIGÉ
  void mettreAJourNomBranche(int numeroNiveau, String brancheId, String nouveauNom) {
    var niveau = _state.getNiveau(numeroNiveau);
    if (niveau != null) {
      try {
        var branche = niveau.branches.firstWhere((b) => b.id == brancheId);
        
        if (branche.nom != nouveauNom) {
          branche.nom = nouveauNom;
          _state.hasChanges = true;
          notifyListeners();
        }
      } catch (e) {
        print('Erreur lors de la mise à jour du nom de branche: $e');
      }
    }
  }

  /// Sélectionne un magasin pour une branche - CORRIGÉ
  void selectionnerMagasin(int numeroNiveau, String brancheId, String magasinId) {
    var niveau = _state.getNiveau(numeroNiveau);
    if (niveau != null) {
      try {
        var branche = niveau.branches.firstWhere((b) => b.id == brancheId);
        
        branche.magasinSelectionneId = magasinId;
        
        // Mettre à jour le nom automatiquement
        var magasin = _state.magasinsDisponibles.firstWhere((m) => m.id == magasinId);
        branche.nom = magasin.nom;
        
        // Mettre à jour le contrôleur de texte
        var controller = getTextController(brancheId);
        controller.text = magasin.nom;
        
        _state.hasChanges = true;
        notifyListeners();
        
      } catch (e) {
        print('Erreur lors de la sélection du magasin: $e');
      }
    }
  }

  /// Définit le parent d'une branche - CORRIGÉ
  void definirParent(int numeroNiveau, String brancheId, String? parentId) {
    if (numeroNiveau == 0) return; // Les racines n'ont pas de parent
    
    var niveau = _state.getNiveau(numeroNiveau);
    if (niveau != null) {
      try {
        var branche = niveau.branches.firstWhere((b) => b.id == brancheId);
        branche.parentId = parentId;
        _state.hasChanges = true;
        notifyListeners();
        
      } catch (e) {
        print('Erreur lors de la définition du parent: $e');
      }
    }
  }

  /// Valide le formulaire
  bool validerFormulaire() {
    bool isValid = _state.validerFormulaire();
    notifyListeners();
    return isValid;
  }

  /// Sauvegarde le formulaire
  Future<bool> sauvegarder() async {
    if (!validerFormulaire()) {
      return false;
    }

    try {
      // Générer la structure de sauvegarde
      var structure = _state.genererStructureSauvegarde();
      
      // Convertir en liste de MagasinNode hiérarchiques
      List<MagasinNode> hierarchie = _convertirStructureEnHierarchie(structure);
      
      // Sauvegarder via le service
      await _arbreService.sauvegarderHierarchie(
        _state.ville, 
        _state.typeMagasin, 
        hierarchie
      );
      
      // Marquer comme sauvegardé
      _state.hasChanges = false;
      notifyListeners();
      
      return true;
      
    } catch (e) {
      _state.erreurGlobale = 'Erreur lors de la sauvegarde: $e';
      notifyListeners();
      return false;
    }
  }

  /// Convertit la structure du formulaire en hiérarchie de MagasinNode
  List<MagasinNode> _convertirStructureEnHierarchie(Map<String, Map<String, String?>> structure) {
    Map<String, String?> relations = structure[_state.typeMagasin] ?? {};
    List<MagasinNode> hierarchie = [];
    
    // Créer un map des magasins par ID
    Map<String, MagasinNode> magasinsById = {};
    for (var magasin in _state.magasinsDisponibles) {
      magasinsById[magasin.id] = magasin.clone();
    }
    
    // Identifier les racines et construire l'arbre
    for (String magasinId in relations.keys) {
      String? parentId = relations[magasinId];
      
      if (parentId == null) {
        // C'est une racine
        var magasin = magasinsById[magasinId];
        if (magasin != null) {
          magasin.setNiveau(0);
          hierarchie.add(magasin);
        }
      }
    }
    
    // Ajouter les enfants récursivement
    for (var racine in hierarchie) {
      _ajouterEnfantsRecursif(racine, relations, magasinsById, 1);
    }
    
    return hierarchie;
  }

  /// Ajoute les enfants récursivement
  void _ajouterEnfantsRecursif(
    MagasinNode parent, 
    Map<String, String?> relations, 
    Map<String, MagasinNode> magasinsById,
    int niveau
  ) {
    // Trouver tous les enfants de ce parent
    List<String> enfantsIds = relations.entries
        .where((entry) => entry.value == parent.id)
        .map((entry) => entry.key)
        .toList();
    
    for (String enfantId in enfantsIds) {
      var enfant = magasinsById[enfantId];
      if (enfant != null) {
        enfant.setNiveau(niveau);
        parent.addChild(enfant);
        
        // Ajouter les enfants de cet enfant
        _ajouterEnfantsRecursif(enfant, relations, magasinsById, niveau + 1);
      }
    }
  }

  /// Réinitialise le formulaire
  void reinitialiser() {
    // Disposer tous les contrôleurs
    for (var controller in _textControllers.values) {
      controller.dispose();
    }
    _textControllers.clear();
    
    // Réinitialiser l'état
    var magasinsActuels = _state.magasinsDisponibles;
    _state = FormulaireArbreSimpleState(
      ville: _state.ville,
      typeMagasin: _state.typeMagasin,
      couleurPrincipale: _state.couleurPrincipale,
      magasinsDisponibles: magasinsActuels,
    );
    
    notifyListeners();
  }

  @override
  void dispose() {
    // Disposer tous les contrôleurs de texte
    for (var controller in _textControllers.values) {
      controller.dispose();
    }
    _textControllers.clear();
    
    _arbreService.dispose();
    super.dispose();
  }
}