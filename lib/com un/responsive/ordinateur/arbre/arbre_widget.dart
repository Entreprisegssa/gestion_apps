// ==========================================
// WIDGETS D'AFFICHAGE DE L'ARBRE CRÉÉ
// ==========================================

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/new_arbre_service.dart';

/// Widget principal pour afficher un arbre hiérarchique créé
class AffichageArbreWidget extends StatelessWidget {
  final String ville;
  final String typeMagasin;
  final List<MagasinNode> hierarchie;
  final Color couleurPrincipale;
  final bool modeCompact;
  final Function(MagasinNode)? onMagasinTap;
  final bool showStatistiques;

  const AffichageArbreWidget({
    super.key,
    required this.ville,
    required this.typeMagasin,
    required this.hierarchie,
    required this.couleurPrincipale,
    this.modeCompact = false,
    this.onMagasinTap,
    this.showStatistiques = true,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // En-tête avec informations de l'arbre
        _buildEnTeteArbre(),
        
        SizedBox(height: 16),
        
        // Statistiques (optionnel)
        if (showStatistiques) ...[
          _buildStatistiques(),
          SizedBox(height: 20),
        ],
        
        // Arbre hiérarchique
        Expanded(
          child: hierarchie.isEmpty 
              ? _buildArbreVide()
              : _buildArbreHierarchique(),
        ),
      ],
    );
  }

  /// En-tête de l'arbre
  Widget _buildEnTeteArbre() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [couleurPrincipale, couleurPrincipale.withOpacity(0.8)],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: couleurPrincipale.withOpacity(0.3),
            blurRadius: 8,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.location_city,
              color: Colors.white,
              size: 24,
            ),
          ),
          
          SizedBox(width: 12),
          
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  ville,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  typeMagasin,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.9),
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          
          Container(
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              'Structure Active',
              style: TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Statistiques de l'arbre
  Widget _buildStatistiques() {
    final stats = _calculerStatistiques();
    
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistiques de l\'Arbre',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: couleurPrincipale,
              ),
            ),
            
            SizedBox(height: 12),
            
            Row(
              children: [
                _buildStatBadge(
                  '${stats['racines']}', 
                  'Racines', 
                  Colors.blue
                ),
                SizedBox(width: 12),
                _buildStatBadge(
                  '${stats['total']}', 
                  'Total', 
                  Colors.green
                ),
                SizedBox(width: 12),
                _buildStatBadge(
                  '${stats['profondeur']}', 
                  'Niveaux', 
                  Colors.orange
                ),
                SizedBox(width: 12),
                _buildStatBadge(
                  '${stats['employes']}', 
                  'Employés', 
                  Colors.purple
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Badge de statistique
  Widget _buildStatBadge(String valeur, String label, Color couleur) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: couleur.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            valeur,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }

  /// Arbre hiérarchique principal
  Widget _buildArbreHierarchique() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(16),
      child: Column(
        children: [
          // Nœud racine ville (optionnel en mode compact)
          if (!modeCompact) ...[
            _buildNoeudVille(),
            SizedBox(height: 20),
            if (hierarchie.isNotEmpty)
              Container(width: 2, height: 20, color: Colors.grey[400]),
          ],
          
          // Racines de l'arbre
          _buildNiveauRacines(),
        ],
      ),
    );
  }

  /// Nœud représentant la ville
  Widget _buildNoeudVille() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [couleurPrincipale, couleurPrincipale.withOpacity(0.7)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: couleurPrincipale.withOpacity(0.3),
            blurRadius: 8,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_city, color: Colors.white, size: 20),
              SizedBox(width: 8),
              Text(
                ville,
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          SizedBox(height: 4),
          Text(
            typeMagasin,
            style: TextStyle(
              color: Colors.white.withOpacity(0.9),
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  /// Niveau des racines
  Widget _buildNiveauRacines() {
    if (hierarchie.isEmpty) return SizedBox.shrink();
    
    if (hierarchie.length == 1) {
      return _buildBrancheVerticale(hierarchie.first, 0);
    }
    
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Ligne horizontale pour connecter multiples racines
        if (hierarchie.length > 1)
          Container(
            height: 2,
            width: (hierarchie.length - 1) * 180.0,
            color: Colors.grey[400],
          ),
        
        SizedBox(height: 10),
        
        // Racines individuelles
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          children: hierarchie.map((racine) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (hierarchie.length > 1)
                  Container(width: 2, height: 20, color: Colors.grey[400]),
                Container(
                  width: 160,
                  child: _buildBrancheVerticale(racine, 0),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Branche verticale récursive
  Widget _buildBrancheVerticale(MagasinNode noeud, int niveau) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Nœud actuel
        _buildCarteMagasin(noeud, niveau),
        
        // Enfants
        if (noeud.children.isNotEmpty) ...[
          SizedBox(height: 15),
          Container(width: 2, height: 20, color: Colors.grey[400]),
          
          if (noeud.children.length == 1)
            _buildBrancheVerticale(noeud.children.first, niveau + 1)
          else
            _buildMultiplesEnfants(noeud.children, niveau + 1),
        ],
      ],
    );
  }

  /// Multiples enfants horizontalement
  Widget _buildMultiplesEnfants(List<MagasinNode> enfants, int niveau) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Ligne horizontale
        Container(
          height: 2,
          width: (enfants.length - 1) * 180.0,
          color: Colors.grey[400],
        ),
        
        SizedBox(height: 10),
        
        // Enfants
        Wrap(
          alignment: WrapAlignment.center,
          spacing: 20,
          children: enfants.map((enfant) {
            return Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 2, height: 20, color: Colors.grey[400]),
                Container(
                  width: 160,
                  child: _buildBrancheVerticale(enfant, niveau),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Carte individuelle d'un magasin
  Widget _buildCarteMagasin(MagasinNode magasin, int niveau) {
    Color couleurNiveau = _getCouleurNiveau(niveau);
    
    return GestureDetector(
      onTap: onMagasinTap != null ? () => onMagasinTap!(magasin) : null,
      child: Container(
        width: modeCompact ? 140 : 160,
        padding: EdgeInsets.all(modeCompact ? 8 : 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: couleurNiveau.withOpacity(0.5)),
          boxShadow: [
            BoxShadow(
              color: couleurNiveau.withOpacity(0.2),
              blurRadius: 6,
              offset: Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Barre de couleur et niveau
            Row(
              children: [
                Expanded(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: couleurNiveau,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                SizedBox(width: 8),
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: couleurNiveau.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'N$niveau',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.bold,
                      color: couleurNiveau,
                    ),
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 8),
            
            // Type de magasin
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: _getCouleurTypeMagasin(magasin.type).withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                magasin.type,
                style: TextStyle(
                  fontSize: modeCompact ? 8 : 9,
                  fontWeight: FontWeight.bold,
                  color: _getCouleurTypeMagasin(magasin.type),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            
            SizedBox(height: 6),
            
            // Nom du magasin
            Text(
              magasin.nom,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: modeCompact ? 12 : 13,
                color: Colors.grey[800],
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
            
            SizedBox(height: 6),
            
            // Informations employés
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people, size: 12, color: Colors.grey[600]),
                SizedBox(width: 4),
                Text(
                  '${magasin.employesIds.length}',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey[600],
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
            
            SizedBox(height: 4),
            
            // Statut actif
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: magasin.isActive ? Colors.green[100] : Colors.red[100],
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    magasin.isActive ? Icons.check_circle : Icons.cancel,
                    size: 8,
                    color: magasin.isActive ? Colors.green[700] : Colors.red[700],
                  ),
                  SizedBox(width: 2),
                  Text(
                    magasin.isActive ? 'Actif' : 'Inactif',
                    style: TextStyle(
                      fontSize: 8,
                      fontWeight: FontWeight.w500,
                      color: magasin.isActive ? Colors.green[700] : Colors.red[700],
                    ),
                  ),
                ],
              ),
            ),
            
            // Indicateur d'enfants
            if (magasin.children.isNotEmpty) ...[
              SizedBox(height: 4),
              Container(
                padding: EdgeInsets.symmetric(horizontal: 4, vertical: 2),
                decoration: BoxDecoration(
                  color: couleurNiveau.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.arrow_downward,
                      size: 8,
                      color: couleurNiveau,
                    ),
                    SizedBox(width: 2),
                    Text(
                      '${magasin.children.length}',
                      style: TextStyle(
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                        color: couleurNiveau,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Arbre vide
  Widget _buildArbreVide() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.account_tree_outlined,
            size: 80,
            color: Colors.grey[300],
          ),
          SizedBox(height: 16),
          Text(
            'Aucune hiérarchie définie',
            style: TextStyle(
              fontSize: 18,
              color: Colors.grey[600],
              fontWeight: FontWeight.w500,
            ),
          ),
          SizedBox(height: 8),
          Text(
            'Créez une structure hiérarchique\npour afficher l\'arbre',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[500],
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MÉTHODES UTILITAIRES
  // ==========================================

  /// Calcule les statistiques de l'arbre
  Map<String, int> _calculerStatistiques() {
    int totalNoeuds = 0;
    int totalEmployes = 0;
    int profondeurMax = 0;
    
    for (var racine in hierarchie) {
      var stats = _calculerStatistiquesNoeud(racine, 0);
      totalNoeuds += stats['noeuds']!;
      totalEmployes += stats['employes']!;
      profondeurMax = math.max(profondeurMax, stats['profondeur']!);
    }
    
    return {
      'racines': hierarchie.length,
      'total': totalNoeuds,
      'profondeur': profondeurMax + 1,
      'employes': totalEmployes,
    };
  }

  /// Calcule les statistiques d'un nœud récursivement
  Map<String, int> _calculerStatistiquesNoeud(MagasinNode noeud, int niveau) {
    int noeuds = 1;
    int employes = noeud.employesIds.length;
    int profondeur = niveau;
    
    for (var enfant in noeud.children) {
      var statsEnfant = _calculerStatistiquesNoeud(enfant, niveau + 1);
      noeuds += statsEnfant['noeuds']!;
      employes += statsEnfant['employes']!;
      profondeur = math.max(profondeur, statsEnfant['profondeur']!);
    }
    
    return {
      'noeuds': noeuds,
      'employes': employes,
      'profondeur': profondeur,
    };
  }

  /// Obtient la couleur selon le niveau
  Color _getCouleurNiveau(int niveau) {
    double opacity = 1.0 - (niveau * 0.15);
    return couleurPrincipale.withOpacity(math.max(opacity, 0.3));
  }

  /// Obtient la couleur selon le type de magasin
  Color _getCouleurTypeMagasin(String type) {
    switch (type) {
      case 'Magasin Principal': return Colors.blue;
      case 'Magasin Central': return Colors.green;
      case 'Sous magasin': return Colors.orange;
      case 'Entrepôt de Stockage': return Colors.purple;
      case 'Entrepôt d\'Export': return Colors.red;
      default: return Colors.grey;
    }
  }
}

/// Widget compact pour affichage en liste
class AffichageArbreCompactWidget extends StatelessWidget {
  final String ville;
  final String typeMagasin;
  final List<MagasinNode> hierarchie;
  final Color couleurPrincipale;
  final Function(MagasinNode)? onMagasinTap;

  const AffichageArbreCompactWidget({
    super.key,
    required this.ville,
    required this.typeMagasin,
    required this.hierarchie,
    required this.couleurPrincipale,
    this.onMagasinTap,
  });

  @override
  Widget build(BuildContext context) {
    return AffichageArbreWidget(
      ville: ville,
      typeMagasin: typeMagasin,
      hierarchie: hierarchie,
      couleurPrincipale: couleurPrincipale,
      modeCompact: true,
      onMagasinTap: onMagasinTap,
      showStatistiques: false,
    );
  }
}

/// Widget pour prévisualisation rapide
class PreviewArbreWidget extends StatelessWidget {
  final String ville;
  final String typeMagasin;
  final int nombreMagasins;
  final int nombreNiveaux;
  final Color couleurPrincipale;
  final VoidCallback? onTap;

  const PreviewArbreWidget({
    super.key,
    required this.ville,
    required this.typeMagasin,
    required this.nombreMagasins,
    required this.nombreNiveaux,
    required this.couleurPrincipale,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Card(
        elevation: 2,
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // En-tête
              Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: couleurPrincipale.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Icon(
                      Icons.account_tree,
                      color: couleurPrincipale,
                      size: 20,
                    ),
                  ),
                  
                  SizedBox(width: 12),
                  
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ville,
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                          ),
                        ),
                        Text(
                          typeMagasin,
                          style: TextStyle(
                            color: Colors.grey[600],
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
                ],
              ),
              
              SizedBox(height: 12),
              
              // Statistiques
              Row(
                children: [
                  _buildMiniStat('$nombreMagasins', 'Magasins', Colors.blue),
                  SizedBox(width: 12),
                  _buildMiniStat('$nombreNiveaux', 'Niveaux', Colors.green),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMiniStat(String valeur, String label, Color couleur) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            valeur,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
          ),
          SizedBox(width: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: couleur,
            ),
          ),
        ],
      ),
    );
  }
}

// Import nécessaire pour math.max
