// ==========================================
// MODÈLES POUR FORMULAIRE SIMPLE D'ARBRE
// ==========================================

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/new_arbre_service.dart';

/// Modèle pour un champ de branche dans le formulaire
class ChampBrancheFormulaire {
  String id;
  String nom;
  String? magasinSelectionneId;
  String? parentId; // null = racine
  int niveau;
  bool isValide;
  String? messageErreur;
  bool isNouvelle;

  ChampBrancheFormulaire({
    required this.id,
    this.nom = '',
    this.magasinSelectionneId,
    this.parentId,
    required this.niveau,
    this.isValide = false,
    this.messageErreur,
    this.isNouvelle = true,
  });

  /// Valide le champ
  bool valider(List<MagasinNode> magasinsDisponibles) {
    messageErreur = null;
    isValide = false;

    if (nom.trim().isEmpty) {
      messageErreur = "Le nom est requis";
      return false;
    }

    if (magasinSelectionneId == null) {
      messageErreur = "Veuillez sélectionner un magasin";
      return false;
    }

    // Vérifier que le magasin existe
    bool magasinExiste = magasinsDisponibles
        .any((m) => m.id == magasinSelectionneId);
    
    if (!magasinExiste) {
      messageErreur = "Magasin non trouvé";
      return false;
    }

    isValide = true;
    return true;
  }

  /// Clone le champ
  ChampBrancheFormulaire clone() {
    return ChampBrancheFormulaire(
      id: id,
      nom: nom,
      magasinSelectionneId: magasinSelectionneId,
      parentId: parentId,
      niveau: niveau,
      isValide: isValide,
      messageErreur: messageErreur,
      isNouvelle: isNouvelle,
    );
  }
}

/// Modèle pour un niveau dans le formulaire
class NiveauFormulaire {
  int numero;
  String titre;
  List<ChampBrancheFormulaire> branches;
  bool isExpanded;
  Color couleur;

  NiveauFormulaire({
    required this.numero,
    required this.titre,
    this.branches = const [],
    this.isExpanded = true,
    required this.couleur,
  }) {
    branches = <ChampBrancheFormulaire>[];
  }

  /// Ajoute une nouvelle branche à ce niveau
  void ajouterBranche() {
    branches.add(ChampBrancheFormulaire(
      id: '${numero}_${DateTime.now().millisecondsSinceEpoch}',
      niveau: numero,
    ));
  }

  /// Supprime une branche
  void supprimerBranche(String brancheId) {
    branches.removeWhere((b) => b.id == brancheId);
  }

  /// Valide tout le niveau
  bool validerNiveau(List<MagasinNode> magasinsDisponibles) {
    bool toutValide = true;
    
    for (var branche in branches) {
      if (!branche.valider(magasinsDisponibles)) {
        toutValide = false;
      }
    }
    
    return toutValide;
  }

  /// Clone le niveau
  NiveauFormulaire clone() {
    return NiveauFormulaire(
      numero: numero,
      titre: titre,
      branches: branches.map((b) => b.clone()).toList(),
      isExpanded: isExpanded,
      couleur: couleur,
    );
  }
}

/// État du formulaire d'arbre simple
class FormulaireArbreSimpleState {
  final String ville;
  final String typeMagasin;
  final Color couleurPrincipale;

  // Données du formulaire
  List<NiveauFormulaire> niveaux;
  List<MagasinNode> magasinsDisponibles;
  
  // États du formulaire
  bool isLoading;
  bool hasChanges;
  bool isValid;
  String? erreurGlobale;
  
  // Configuration
  int niveauMaximum;
  bool autoSave;
  bool allowMultipleBranchesParNiveau;

  FormulaireArbreSimpleState({
    required this.ville,
    required this.typeMagasin,
    required this.couleurPrincipale,
    this.niveaux = const [],
    this.magasinsDisponibles = const [],
    this.isLoading = false,
    this.hasChanges = false,
    this.isValid = false,
    this.erreurGlobale,
    this.niveauMaximum = 5,
    this.autoSave = false,
    this.allowMultipleBranchesParNiveau = true,
  }) {
    niveaux = <NiveauFormulaire>[];
    _initialiserNiveauxDefaut();
  }

  /// Initialise les niveaux par défaut
  void _initialiserNiveauxDefaut() {
    if (niveaux.isEmpty) {
      // Niveau racine (niveau 0)
      niveaux.add(NiveauFormulaire(
        numero: 0,
        titre: "Niveau Racine",
        couleur: couleurPrincipale,
      ));
    }
  }

  /// Ajoute un nouveau niveau
  void ajouterNiveau() {
    if (niveaux.length < niveauMaximum) {
      int numeroNiveau = niveaux.length;
      niveaux.add(NiveauFormulaire(
        numero: numeroNiveau,
        titre: "Niveau $numeroNiveau",
        couleur: couleurPrincipale.withOpacity(0.8 - (numeroNiveau * 0.1)),
      ));
      hasChanges = true;
    }
  }

  /// Supprime un niveau
  void supprimerNiveau(int numeroNiveau) {
    if (numeroNiveau > 0 && numeroNiveau < niveaux.length) {
      niveaux.removeWhere((n) => n.numero == numeroNiveau);
      
      // Réorganiser les numéros de niveaux
      for (int i = 0; i < niveaux.length; i++) {
        niveaux[i].numero = i;
        niveaux[i].titre = i == 0 ? "Niveau Racine" : "Niveau $i";
        
        // Mettre à jour les branches
        for (var branche in niveaux[i].branches) {
          branche.niveau = i;
        }
      }
      
      hasChanges = true;
    }
  }

  /// Obtient un niveau par son numéro
  NiveauFormulaire? getNiveau(int numero) {
    try {
      return niveaux.firstWhere((n) => n.numero == numero);
    } catch (e) {
      return null;
    }
  }

  /// Obtient toutes les branches d'un niveau donné
  List<ChampBrancheFormulaire> getBranchesNiveau(int numero) {
    var niveau = getNiveau(numero);
    return niveau?.branches ?? [];
  }

  /// Obtient les magasins déjà utilisés
  Set<String> getMagasinsUtilises() {
    Set<String> utilises = {};
    for (var niveau in niveaux) {
      for (var branche in niveau.branches) {
        if (branche.magasinSelectionneId != null) {
          utilises.add(branche.magasinSelectionneId!);
        }
      }
    }
    return utilises;
  }

  /// Obtient les magasins disponibles pour sélection
  List<MagasinNode> getMagasinsDisponiblesPourSelection() {
    Set<String> utilises = getMagasinsUtilises();
    return magasinsDisponibles
        .where((m) => !utilises.contains(m.id))
        .toList();
  }

  /// Valide le formulaire complet
  bool validerFormulaire() {
    isValid = true;
    erreurGlobale = null;

    // Vérifier qu'il y a au moins une branche au niveau racine
    var niveauRacine = getNiveau(0);
    if (niveauRacine == null || niveauRacine.branches.isEmpty) {
      isValid = false;
      erreurGlobale = "Au moins une branche racine est requise";
      return false;
    }

    // Valider chaque niveau
    for (var niveau in niveaux) {
      if (!niveau.validerNiveau(magasinsDisponibles)) {
        isValid = false;
      }
    }

    // Vérifier la cohérence des relations parent-enfant
    if (!_verifierCoherenceRelations()) {
      isValid = false;
      erreurGlobale = "Incohérence dans les relations parent-enfant";
      return false;
    }

    if (!isValid && erreurGlobale == null) {
      erreurGlobale = "Veuillez corriger les erreurs dans le formulaire";
    }

    return isValid;
  }

  /// Vérifie la cohérence des relations
  bool _verifierCoherenceRelations() {
    for (var niveau in niveaux) {
      if (niveau.numero == 0) continue; // Skip racine
      
      for (var branche in niveau.branches) {
        if (branche.parentId != null) {
          // Vérifier que le parent existe au niveau supérieur
          var niveauParent = getNiveau(niveau.numero - 1);
          if (niveauParent == null) return false;
          
          bool parentTrouve = niveauParent.branches
              .any((b) => b.id == branche.parentId);
          
          if (!parentTrouve) return false;
        }
      }
    }
    return true;
  }

  /// Génère la structure pour sauvegarde
  Map<String, Map<String, String?>> genererStructureSauvegarde() {
    Map<String, String?> relations = {};
    
    for (var niveau in niveaux) {
      for (var branche in niveau.branches) {
        if (branche.magasinSelectionneId != null) {
          String? parentMagasinId;
          
          if (branche.parentId != null) {
            // Trouver le magasin du parent
            for (var niveauParent in niveaux) {
              var brancheParent = niveauParent.branches
                  .firstWhere((b) => b.id == branche.parentId, 
                             orElse: () => throw StateError('Parent non trouvé'));
              parentMagasinId = brancheParent.magasinSelectionneId;
              break;
            }
          }
          
          relations[branche.magasinSelectionneId!] = parentMagasinId;
        }
      }
    }
    
    return {typeMagasin: relations};
  }

  /// Clone l'état
  FormulaireArbreSimpleState clone() {
    return FormulaireArbreSimpleState(
      ville: ville,
      typeMagasin: typeMagasin,
      couleurPrincipale: couleurPrincipale,
      niveaux: niveaux.map((n) => n.clone()).toList(),
      magasinsDisponibles: List.from(magasinsDisponibles),
      isLoading: isLoading,
      hasChanges: hasChanges,
      isValid: isValid,
      erreurGlobale: erreurGlobale,
      niveauMaximum: niveauMaximum,
      autoSave: autoSave,
      allowMultipleBranchesParNiveau: allowMultipleBranchesParNiveau,
    );
  }

  /// Statistiques du formulaire
  Map<String, dynamic> getStatistiques() {
    return {
      'niveaux_total': niveaux.length,
      'branches_total': niveaux.fold<int>(0, (sum, n) => sum + n.branches.length),
      'magasins_utilises': getMagasinsUtilises().length,
      'magasins_disponibles': getMagasinsDisponiblesPourSelection().length,
      'is_valid': isValid,
      'has_changes': hasChanges,
    };
  }
}