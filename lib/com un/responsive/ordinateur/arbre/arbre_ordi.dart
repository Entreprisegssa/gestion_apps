import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/new_arbre_service.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/arbre/editer_arbre_ordi.dart';
// Import du formulaire d'édition que vous avez fourni

import 'package:gestion_apps/com%20un/responsive/ordinateur/arbre/forms_arbre_controller.dart';

/// Types de structures
enum TypeStructure { magasins, entrepotStockage, entrepotExport }

extension TypeStructureExt on TypeStructure {
  String get nom {
    switch (this) {
      case TypeStructure.magasins:
        return 'Magasins';
      case TypeStructure.entrepotStockage:
        return 'Entrepôts Stockage';
      case TypeStructure.entrepotExport:
        return 'Entrepôts Export';
    }
  }

  Color get couleur {
    switch (this) {
      case TypeStructure.magasins:
        return Colors.blue;
      case TypeStructure.entrepotStockage:
        return Colors.orange;
      case TypeStructure.entrepotExport:
        return Colors.green;
    }
  }

  IconData get icone {
    switch (this) {
      case TypeStructure.magasins:
        return Icons.store;
      case TypeStructure.entrepotStockage:
        return Icons.warehouse;
      case TypeStructure.entrepotExport:
        return Icons.flight_takeoff;
    }
  }

  List<String> get sousTypes {
    switch (this) {
      case TypeStructure.magasins:
        return ['Magasin Principal', 'Magasin Central', 'Sous magasin'];
      case TypeStructure.entrepotStockage:
        return ['Entrepôt de Stockage'];
      case TypeStructure.entrepotExport:
        return ['Entrepôt d\'Export'];
    }
  }
}

/// Widget principal ArbreOrdi simplifié
class ArbreOrdi extends StatefulWidget {
  const ArbreOrdi({super.key});

  @override
  State<ArbreOrdi> createState() => _ArbreOrdiState();
}

class _ArbreOrdiState extends State<ArbreOrdi>
    with SingleTickerProviderStateMixin {
  // Service
  final MagasinArbreService _service = MagasinArbreService();

  // État simple
  String? _villeSelectionnee;
  TypeStructure _typeSelectionne = TypeStructure.magasins;
  List<String> _villes = [];
  List<MagasinNode> _arbres = [];
  bool _isLoading = true;
  bool _menuVisible = false;
  String? _erreur;

  // Animation
  late AnimationController _menuController;
  late Animation<Offset> _menuAnimation;

  @override
  void initState() {
    super.initState();
    _initAnimation();
    _charger();
  }

  @override
  void dispose() {
    _menuController.dispose();
    _service.dispose();
    super.dispose();
  }

  /// Initialise l'animation du menu
  void _initAnimation() {
    _menuController = AnimationController(
      duration: Duration(milliseconds: 300),
      vsync: this,
    );

    _menuAnimation = Tween<Offset>(
      begin: Offset(-1.0, 0.0),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _menuController,
      curve: Curves.easeOut,
    ));
  }

  /// Charge les données
  Future<void> _charger() async {
    setState(() => _isLoading = true);

    try {
      _service.initialize();
      final villes = await _service.getVillesAvecMagasins();

      setState(() {
        _villes = villes;
        _villeSelectionnee = villes.isNotEmpty ? villes.first : null;
        _isLoading = false;
      });

      if (_villeSelectionnee != null) {
        await _chargerArbre();
      }
    } catch (e) {
      setState(() {
        _erreur = e.toString();
        _isLoading = false;
      });
    }
  }

  /// Charge l'arbre pour la ville/type sélectionné
  Future<void> _chargerArbre() async {
    if (_villeSelectionnee == null) return;

    try {
      List<MagasinNode> tousArbres = [];

      for (String sousType in _typeSelectionne.sousTypes) {
        final arbres = await _service.getHierarchieParVilleEtType(
            _villeSelectionnee!, sousType);
        tousArbres.addAll(arbres);
      }

      setState(() {
        _arbres = tousArbres;
        _erreur = null;
      });
    } catch (e) {
      setState(() => _erreur = e.toString());
    }
  }

  /// Actions utilisateur
  void _changerVille(String? ville) {
    if (ville != null) {
      setState(() => _villeSelectionnee = ville);
      _chargerArbre();
    }
  }

  void _changerType(TypeStructure type) {
    setState(() => _typeSelectionne = type);
    _chargerArbre();
  }

  void _toggleMenu() {
    setState(() => _menuVisible = !_menuVisible);
    if (_menuVisible) {
      _menuController.forward();
    } else {
      _menuController.reverse();
    }
  }

  void _ouvrirEditeur() {
    if (_villeSelectionnee == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veuillez sélectionner une ville'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Fermer le menu si ouvert
    if (_menuVisible) {
      _toggleMenu();
    }

    // Naviguer vers votre FormulaireArbreSimpleWidget
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => FormulaireArbreSimpleWidget(
          controller: FormulaireArbreSimpleController(
            ville: _villeSelectionnee!,
            typeMagasin: _getTypeMagasinString(_typeSelectionne),
            couleurPrincipale: _typeSelectionne.couleur,
          ),
          onSauvegardeReussie: () {
            // Retour et rechargement des données
            Navigator.pop(context);
            _chargerArbre();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Row(
                  children: [
                    Icon(Icons.check_circle, color: Colors.white),
                    SizedBox(width: 8),
                    Text('Structure sauvegardée avec succès'),
                  ],
                ),
                backgroundColor: Colors.green,
                behavior: SnackBarBehavior.floating,
              ),
            );
          },
          onAnnuler: () {
            Navigator.pop(context);
          },
        ),
      ),
    );
  }

  /// Convertit TypeStructure en string pour le formulaire
  String _getTypeMagasinString(TypeStructure type) {
    switch (type) {
      case TypeStructure.magasins:
        return 'Magasin Principal'; // Type principal pour l'édition
      case TypeStructure.entrepotStockage:
        return 'Entrepôt de Stockage';
      case TypeStructure.entrepotExport:
        return 'Entrepôt d\'Export';
    }
  }

  /// Obtient la couleur selon le niveau
  Color _getCouleurNiveau(int niveau) {
    return _typeSelectionne.couleur.withOpacity(1.0 - (niveau * 0.15));
  }

  /// Calcule les statistiques
  Map<String, int> _getStats() {
    if (_arbres.isEmpty) return {'total': 0, 'racines': 0, 'niveaux': 0};

    int total = 0;
    int niveauxMax = 0;

    for (var racine in _arbres) {
      final stats = _calculerStats(racine, 1);
      total += stats['total']!;
      niveauxMax = math.max(niveauxMax, stats['niveaux']!);
    }

    return {
      'total': total,
      'racines': _arbres.length,
      'niveaux': niveauxMax,
    };
  }

  Map<String, int> _calculerStats(MagasinNode node, int niveau) {
    int total = 1;
    int niveauxMax = niveau;

    for (var enfant in node.children) {
      final statsEnfant = _calculerStats(enfant, niveau + 1);
      total += statsEnfant['total']!;
      niveauxMax = math.max(niveauxMax, statsEnfant['niveaux']!);
    }

    return {'total': total, 'niveaux': niveauxMax};
  }
  // ==========================================
// ARBRE ORDI SIMPLE V2 - INTERFACE ET AFFICHAGE
// ==========================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: Stack(
        children: [
          // Contenu principal
          _buildContenu(),

          // Menu latéral
          _buildMenu(),

          // Bouton menu
          _buildBoutonMenu(),

          // Chargement
          if (_isLoading) _buildChargement(),
        ],
      ),
    );
  }

  /// Contenu principal
  Widget _buildContenu() {
    return Column(
      children: [
        // En-tête simple
        _buildEnTete(),

        // Zone d'arbre
        Expanded(child: _buildZoneArbre()),
      ],
    );
  }

  /// En-tête épuré
  Widget _buildEnTete() {
    final stats = _getStats();

    return Container(
      height: 60,
      padding: EdgeInsets.symmetric(horizontal: 80, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Colors.grey[200]!)),
      ),
      child: Row(
        children: [
          // Contexte
          if (_villeSelectionnee != null) ...[
            Container(
              padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: _typeSelectionne.couleur.withOpacity(0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                _villeSelectionnee!,
                style: TextStyle(
                  color: _typeSelectionne.couleur,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            SizedBox(width: 12),
            Text(
              _typeSelectionne.nom,
              style: TextStyle(color: Colors.grey[600]),
            ),
          ],

          Spacer(),

          // Stats
          if (stats['total']! > 0) ...[
            _buildStatChip('${stats['total']}', 'éléments'),
            SizedBox(width: 12),
            _buildStatChip('${stats['racines']}', 'racines'),
          ],

          Spacer(),

          // Actions
          if (stats['total']! > 0) ...[
            IconButton(
              onPressed: _chargerArbre,
              icon: Icon(Icons.refresh, size: 20),
              tooltip: 'Actualiser',
            ),
            SizedBox(width: 8),
            ElevatedButton.icon(
              onPressed: _ouvrirEditeur,
              icon: Icon(Icons.edit, size: 18),
              label: Text('Éditer'),
              style: ElevatedButton.styleFrom(
                backgroundColor: _typeSelectionne.couleur,
                foregroundColor: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatChip(String valeur, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          valeur,
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(color: Colors.grey[600], fontSize: 12),
        ),
      ],
    );
  }

  /// Zone d'arbre
  Widget _buildZoneArbre() {
    if (_erreur != null) {
      return _buildErreur();
    }

    if (_villeSelectionnee == null) {
      return _buildSelectionVille();
    }

    if (_arbres.isEmpty) {
      return _buildAucunArbre();
    }

    return _buildArbres();
  }

  /// Affichage des arbres
  Widget _buildArbres() {
    return SingleChildScrollView(
      padding: EdgeInsets.all(40),
      child: Center(
        child: Column(
          children: [
            // Nœud ville
            _buildNoeudVille(),

            SizedBox(height: 30),

            // Ligne de connexion
            Container(width: 2, height: 20, color: _typeSelectionne.couleur),

            SizedBox(height: 20),

            // Arbres
            if (_arbres.length == 1)
              _buildBranche(_arbres.first, 1)
            else
              _buildRacinesMultiples(),
          ],
        ),
      ),
    );
  }

  /// Nœud ville
  Widget _buildNoeudVille() {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      decoration: BoxDecoration(
        color: _typeSelectionne.couleur.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _typeSelectionne.couleur.withOpacity(0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.location_city, color: _typeSelectionne.couleur, size: 18),
          SizedBox(width: 8),
          Text(
            _villeSelectionnee!,
            style: TextStyle(
              color: _typeSelectionne.couleur,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  /// Racines multiples
  Widget _buildRacinesMultiples() {
    return Column(
      children: [
        // Ligne horizontale
        Container(
          height: 2,
          width: (_arbres.length - 1) * 180.0,
          color: _typeSelectionne.couleur,
        ),

        SizedBox(height: 15),

        // Racines
        Wrap(
          spacing: 25,
          children: _arbres.map((racine) {
            return Column(
              children: [
                Container(
                    width: 2, height: 15, color: _typeSelectionne.couleur),
                _buildBranche(racine, 1),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Branche récursive
  Widget _buildBranche(MagasinNode node, int niveau) {
    return Column(
      children: [
        // Carte magasin
        _buildCarteMagasin(node, niveau),

        // Enfants
        if (node.children.isNotEmpty) ...[
          SizedBox(height: 20),
          Container(width: 2, height: 15, color: _getCouleurNiveau(niveau)),
          if (node.children.length == 1)
            _buildBranche(node.children.first, niveau + 1)
          else
            _buildEnfantsMultiples(node.children, niveau + 1),
        ],
      ],
    );
  }

  /// Enfants multiples
  Widget _buildEnfantsMultiples(List<MagasinNode> enfants, int niveau) {
    return Column(
      children: [
        // Ligne horizontale
        Container(
          height: 2,
          width: (enfants.length - 1) * 160.0,
          color: _getCouleurNiveau(niveau),
        ),

        SizedBox(height: 15),

        // Enfants
        Wrap(
          spacing: 20,
          children: enfants.map((enfant) {
            return Column(
              children: [
                Container(
                    width: 2, height: 15, color: _getCouleurNiveau(niveau)),
                _buildBranche(enfant, niveau),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  /// Carte magasin avec couleurs par type
  Widget _buildCarteMagasin(MagasinNode magasin, int niveau) {
    Color couleurType = _getCouleurTypeMagasin(magasin.type);
    Color couleurNiveau = _getCouleurNiveau(niveau);

    return GestureDetector(
      onTap: () => _afficherDetails(magasin),
      child: Container(
        width: 150,
        padding: EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: couleurType, width: 2),
          boxShadow: [
            BoxShadow(
              color: couleurType.withOpacity(0.2),
              blurRadius: 8,
              offset: Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            // En-tête avec barre de couleur type
            Row(
              children: [
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: couleurNiveau.withOpacity(0.2),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    'N$niveau',
                    style: TextStyle(
                      fontSize: 9,
                      color: couleurNiveau,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Spacer(),
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: magasin.isActive ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),

            SizedBox(height: 8),

            // Barre de couleur type
            Container(
              width: double.infinity,
              height: 3,
              decoration: BoxDecoration(
                color: couleurType,
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            SizedBox(height: 8),

            // Nom
            Text(
              magasin.nom,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 12,
                color: Colors.grey[800],
              ),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.ellipsis,
            ),

            SizedBox(height: 4),

            // Type avec couleur spécifique
            Container(
              padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: couleurType.withOpacity(0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                magasin.type,
                style: TextStyle(
                  fontSize: 9,
                  color: couleurType,
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),

            SizedBox(height: 8),

            // Infos
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.people, size: 10, color: Colors.grey[600]),
                SizedBox(width: 2),
                Text(
                  '${magasin.employesIds.length}',
                  style: TextStyle(fontSize: 10, color: Colors.grey[600]),
                ),
                if (magasin.children.isNotEmpty) ...[
                  SizedBox(width: 8),
                  Icon(Icons.arrow_downward, size: 8, color: couleurNiveau),
                  SizedBox(width: 2),
                  Text(
                    '${magasin.children.length}',
                    style: TextStyle(
                        fontSize: 9,
                        color: couleurNiveau,
                        fontWeight: FontWeight.bold),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Obtient la couleur selon le type de magasin
  Color _getCouleurTypeMagasin(String type) {
    switch (type) {
      case 'Magasin Principal':
        return Colors.red.shade600;
      case 'Magasin Central':
        return Colors.blue.shade600;
      case 'Sous magasin':
        return Colors.purple.shade600;
      case 'Entrepôt de Stockage':
        return Colors.orange.shade600;
      case 'Entrepôt d\'Export':
        return Colors.green.shade600;
      default:
        return Colors.grey.shade600;
    }
  }

  /// Affiche les détails d'un magasin avec couleurs
  void _afficherDetails(MagasinNode magasin) {
    Color couleurType = _getCouleurTypeMagasin(magasin.type);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        title: Row(
          children: [
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: couleurType.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _typeSelectionne.icone,
                color: couleurType,
                size: 20,
              ),
            ),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    magasin.nom,
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: couleurType.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      magasin.type,
                      style: TextStyle(
                        fontSize: 11,
                        color: couleurType,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildDetailRow(
                'Ville', magasin.ville, Icons.location_on, Colors.blue),
            _buildDetailRow(
                'Employés',
                '${magasin.employesIds.length} personnes',
                Icons.people,
                Colors.green),
            _buildDetailRow(
              'Statut',
              magasin.isActive ? "Actif" : "Inactif",
              magasin.isActive ? Icons.check_circle : Icons.cancel,
              magasin.isActive ? Colors.green : Colors.red,
            ),
            if (magasin.children.isNotEmpty)
              _buildDetailRow('Enfants', '${magasin.children.length} éléments',
                  Icons.arrow_downward, couleurType),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Fermer'),
          ),
        ],
      ),
    );
  }

  /// Ligne de détail avec icône
  Widget _buildDetailRow(
      String label, String valeur, IconData icone, Color couleur) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icone, size: 16, color: couleur),
          SizedBox(width: 8),
          Text(
            '$label: ',
            style: TextStyle(fontSize: 13, color: Colors.grey[600]),
          ),
          Expanded(
            child: Text(
              valeur,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }
  // ==========================================
// ARBRE ORDI SIMPLE V2 - MENU ET ÉTATS FINAUX
// ==========================================

  /// Menu latéral simple
  Widget _buildMenu() {
    return SlideTransition(
      position: _menuAnimation,
      child: Container(
        width: 320, // Largeur augmentée de 250 à 320
        height: double.infinity,
        color: Colors.white,
        child: Column(
          children: [
            // En-tête menu (reste fixe)
            Container(
              width: double.infinity,
              padding: EdgeInsets.fromLTRB(20, 50, 20, 20),
              color: Colors.grey[100],
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.tune, color: Colors.grey[700]),
                  SizedBox(height: 8),
                  Text(
                    'Configuration',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            // Contenu scrollable
            Expanded(
              child: SingleChildScrollView(
                padding: EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Sélecteur ville
                    Text(
                      'Ville',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 8),
                    Container(
                      width: double.infinity,
                      padding:
                          EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.grey[300]!),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: DropdownButton<String>(
                        value: _villeSelectionnee,
                        hint: Text('Choisir une ville'),
                        isExpanded: true,
                        underline: Container(),
                        items: _villes.map((ville) {
                          return DropdownMenuItem(
                            value: ville,
                            child: Text(ville),
                          );
                        }).toList(),
                        onChanged: _changerVille,
                      ),
                    ),

                    SizedBox(height: 20),

                    // Sélecteur type
                    Text(
                      'Type de Structure',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                    SizedBox(height: 12),

                    ...TypeStructure.values.map((type) {
                      bool isSelected = _typeSelectionne == type;
                      return Container(
                        margin: EdgeInsets.only(bottom: 8),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: () => _changerType(type),
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? type.couleur.withOpacity(0.1)
                                    : null,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: isSelected
                                      ? type.couleur
                                      : Colors.grey[300]!,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    type.icone,
                                    color:
                                        isSelected ? type.couleur : Colors.grey,
                                    size: 20,
                                  ),
                                  SizedBox(width: 12),
                                  Expanded(
                                    child: Text(
                                      type.nom,
                                      style: TextStyle(
                                        fontWeight: isSelected
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                        color: isSelected
                                            ? type.couleur
                                            : Colors.black,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    }).toList(),

                    SizedBox(height: 20),

                    // Stats si disponibles
                    if (_arbres.isNotEmpty) _buildStatsMenu(),

                    SizedBox(height: 20),

                    // Légende des couleurs
                    _buildLegendeCouleursMenu(),

                    SizedBox(
                        height:
                            20), // Espace supplémentaire pour éviter que le contenu soit coupé
                  ],
                ),
              ),
            ),

            // Actions menu (restent fixes en bas)
            Container(
              padding: EdgeInsets.all(20),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: Colors.grey[200]!)),
              ),
              child: Column(
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _arbres.isNotEmpty ? _ouvrirEditeur : null,
                      icon: Icon(Icons.edit),
                      label: Text('Éditer'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _typeSelectionne.couleur,
                        foregroundColor: Colors.white,
                      ),
                    ),
                  ),
                  SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _charger,
                      icon: Icon(Icons.refresh),
                      label: Text('Actualiser'),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Stats dans le menu
  Widget _buildStatsMenu() {
    final stats = _getStats();
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _typeSelectionne.couleur.withOpacity(0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: _typeSelectionne.couleur.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Statistiques',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
          SizedBox(height: 8),
          _buildStatRow('Total', '${stats['total']}'),
          _buildStatRow('Racines', '${stats['racines']}'),
          _buildStatRow('Niveaux', '${stats['niveaux']}'),
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String valeur) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 11, color: Colors.grey[600])),
          Text(valeur,
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  /// Légende des couleurs par type
  Widget _buildLegendeCouleursMenu() {
    final typesAffiches = [
      'Magasin Principal',
      'Magasin Central',
      'Sous magasin',
      'Entrepôt de Stockage',
      'Entrepôt d\'Export'
    ];

    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Légende des couleurs',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
          ),
          SizedBox(height: 8),
          ...typesAffiches.map((type) {
            Color couleur = _getCouleurTypeMagasin(type);
            return Padding(
              padding: EdgeInsets.symmetric(vertical: 2),
              child: Row(
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: couleur,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      type,
                      style: TextStyle(fontSize: 10, color: Colors.grey[700]),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ],
      ),
    );
  }

  /// Bouton menu flottant
  Widget _buildBoutonMenu() {
    return Positioned(
      top: 20,
      left: 20,
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        elevation: 4,
        child: InkWell(
          onTap: _toggleMenu,
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: EdgeInsets.all(12),
            child: Icon(
              Icons.menu,
              color: _typeSelectionne.couleur,
              size: 22,
            ),
          ),
        ),
      ),
    );
  }

  /// États vides et erreurs

  /// Chargement
  Widget _buildChargement() {
    return Container(
      color: Colors.white.withOpacity(0.8),
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: _typeSelectionne.couleur),
            SizedBox(height: 16),
            Text('Chargement...'),
          ],
        ),
      ),
    );
  }

  /// Sélection ville
  Widget _buildSelectionVille() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.location_city, size: 64, color: Colors.grey[400]),
          SizedBox(height: 16),
          Text(
            'Sélectionnez une ville',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Ouvrez le menu pour choisir une ville',
            style: TextStyle(color: Colors.grey[600]),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _toggleMenu,
            icon: Icon(Icons.menu),
            label: Text('Ouvrir le menu'),
          ),
        ],
      ),
    );
  }

  /// Aucun arbre
  Widget _buildAucunArbre() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _typeSelectionne.icone,
            size: 64,
            color: _typeSelectionne.couleur.withOpacity(0.5),
          ),
          SizedBox(height: 16),
          Text(
            'Aucun ${_typeSelectionne.nom.toLowerCase()}',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            'Pas de structure dans $_villeSelectionnee',
            style: TextStyle(color: Colors.grey[600]),
          ),
        ],
      ),
    );
  }

  /// Erreur
  Widget _buildErreur() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.error, size: 64, color: Colors.red[400]),
          SizedBox(height: 16),
          Text(
            'Erreur de chargement',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          SizedBox(height: 8),
          Text(
            _erreur!,
            style: TextStyle(color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: _charger,
            icon: Icon(Icons.refresh),
            label: Text('Réessayer'),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
          ),
        ],
      ),
    );
  }
}
