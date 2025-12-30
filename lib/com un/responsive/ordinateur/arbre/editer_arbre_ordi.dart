// ==========================================
// INTERFACE UTILISATEUR DU FORMULAIRE SIMPLE - PARTIE 1
// ==========================================

import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/firebasedata/new_arbre_service.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/arbre/class_arbre.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/arbre/forms_arbre_controller.dart';

/// Widget principal du formulaire simple d'arbre
class FormulaireArbreSimpleWidget extends StatefulWidget {
  final FormulaireArbreSimpleController controller;
  final VoidCallback? onSauvegardeReussie;
  final VoidCallback? onAnnuler;

  const FormulaireArbreSimpleWidget({
    super.key,
    required this.controller,
    this.onSauvegardeReussie,
    this.onAnnuler,
  });

  @override
  State<FormulaireArbreSimpleWidget> createState() =>
      _FormulaireArbreSimpleWidgetState();
}

class _FormulaireArbreSimpleWidgetState
    extends State<FormulaireArbreSimpleWidget> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChange);
    widget.controller.initialiser();
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChange);
    _scrollController.dispose();
    super.dispose();
  }

  void _onControllerChange() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller.state;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: _buildAppBar(),
      body: state.isLoading ? _buildChargement() : _buildContenuFormulaire(),
      bottomNavigationBar: _buildBarreActions(),
    );
  }

  /// AppBar du formulaire
  PreferredSizeWidget _buildAppBar() {
    final state = widget.controller.state;

    return AppBar(
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Créer Hiérarchie d\'Arbre',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          Text(
            '${state.ville} • ${state.typeMagasin}',
            style: TextStyle(fontSize: 12, color: Colors.grey[600]),
          ),
        ],
      ),
      backgroundColor: Colors.white,
      foregroundColor: Colors.black87,
      elevation: 1,
      actions: [
        // Indicateur de modifications
        if (state.hasChanges)
          Container(
            margin: EdgeInsets.only(right: 8),
            padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.orange[100],
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit, size: 12, color: Colors.orange[700]),
                SizedBox(width: 4),
                Text(
                  'Modifié',
                  style: TextStyle(fontSize: 11, color: Colors.orange[700]),
                ),
              ],
            ),
          ),

        // Bouton d'aide
        IconButton(
          icon: Icon(Icons.help_outline),
          onPressed: _afficherAide,
          tooltip: 'Aide',
        ),
      ],
    );
  }

  /// Affichage de chargement
  Widget _buildChargement() {
    return Center(
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(
                    widget.controller.state.couleurPrincipale),
              ),
              SizedBox(height: 16),
              Text(
                'Chargement des données...',
                style: TextStyle(fontSize: 16),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Contenu principal du formulaire
  Widget _buildContenuFormulaire() {
    final state = widget.controller.state;

    return SingleChildScrollView(
      controller: _scrollController,
      padding: EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête du formulaire
          _buildEnTeteFormulaire(),

          SizedBox(height: 24),

          // Message d'erreur global
          if (state.erreurGlobale != null)
            _buildMessageErreur(state.erreurGlobale!),

          // Statistiques rapides
          _buildStatistiques(),

          SizedBox(height: 20),

          // Niveaux du formulaire
          ...state.niveaux.map((niveau) => _buildNiveauFormulaire(niveau)),

          SizedBox(height: 20),

          // Bouton d'ajout de niveau
          _buildBoutonAjoutNiveau(),

          SizedBox(height: 100), // Espace pour la barre d'actions
        ],
      ),
    );
  }

  /// En-tête du formulaire
  Widget _buildEnTeteFormulaire() {
    final state = widget.controller.state;

    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: state.couleurPrincipale.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.account_tree,
                    color: state.couleurPrincipale,
                    size: 24,
                  ),
                ),
                SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Configuration de l\'Arbre Hiérarchique',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: state.couleurPrincipale,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Créez la structure hiérarchique en ajoutant des branches par niveau',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Message d'erreur global
  Widget _buildMessageErreur(String erreur) {
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: 20),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.red[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red, size: 20),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              erreur,
              style: TextStyle(color: Colors.red[700], fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }

  /// Statistiques du formulaire
  Widget _buildStatistiques() {
    final stats = widget.controller.state.getStatistiques();

    return Card(
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          children: [
            Expanded(
              child: _buildStatBadge(
                  '${stats['niveaux_total']}', 'Niveaux', Colors.blue),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatBadge(
                  '${stats['branches_total']}', 'Branches', Colors.green),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatBadge(
                  '${stats['magasins_utilises']}', 'Utilisés', Colors.orange),
            ),
            SizedBox(width: 12),
            Expanded(
              child: _buildStatBadge('${stats['magasins_disponibles']}',
                  'Disponibles', Colors.purple),
            ),
          ],
        ),
      ),
    );
  }

  /// Badge de statistique - CORRIGÉ POUR ÉVITER LES ERREURS DE LAYOUT
  Widget _buildStatBadge(String valeur, String label, Color couleur) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: couleur.withOpacity(0.1),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: couleur.withOpacity(0.3)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            valeur,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: couleur,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: couleur,
            ),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  /// Widget pour un niveau du formulaire - CORRIGÉ
  Widget _buildNiveauFormulaire(NiveauFormulaire niveau) {
    return Container(
      margin: EdgeInsets.only(bottom: 16),
      child: Card(
        elevation: niveau.numero == 0 ? 4 : 2,
        child: Theme(
          data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
          child: ExpansionTile(
            initiallyExpanded: niveau.isExpanded,
            onExpansionChanged: (expanded) {
              setState(() {
                niveau.isExpanded = expanded;
              });
            },
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: niveau.couleur.withOpacity(0.2),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Center(
                child: Text(
                  '${niveau.numero}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: niveau.couleur,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
            title: Text(
              niveau.titre,
              style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            subtitle: Text(
              '${niveau.branches.length} branche${niveau.branches.length > 1 ? 's' : ''}',
              style: TextStyle(color: Colors.grey[600]),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Bouton d'ajout de branche - CORRIGÉ
                Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(20),
                    onTap: () {
                      widget.controller.ajouterBranche(niveau.numero);
                    },
                    child: Container(
                      padding: EdgeInsets.all(8),
                      child: Icon(
                        Icons.add_circle_outline,
                        color: niveau.couleur,
                        size: 20,
                      ),
                    ),
                  ),
                ),

                // Bouton de suppression du niveau
                if (niveau.numero > 0)
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(20),
                      onTap: () => _confirmerSuppressionNiveau(niveau.numero),
                      child: Container(
                        padding: EdgeInsets.all(8),
                        child: Icon(
                          Icons.delete_outline,
                          color: Colors.red,
                          size: 20,
                        ),
                      ),
                    ),
                  ),

                // Icône d'expansion
                Icon(
                  niveau.isExpanded ? Icons.expand_less : Icons.expand_more,
                  color: niveau.couleur,
                ),
              ],
            ),
            children: [
              Padding(
                padding: EdgeInsets.all(16),
                child: Column(
                  children: [
                    // Branches du niveau
                    ...niveau.branches
                        .map((branche) => _buildChampBranche(niveau, branche)),

                    // Message si aucune branche
                    if (niveau.branches.isEmpty)
                      _buildMessageAucuneBranche(niveau),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Champ pour une branche - CORRIGÉ AVEC NOUVELLES COULEURS
  Widget _buildChampBranche(
      NiveauFormulaire niveau, ChampBrancheFormulaire branche) {
    final controller = widget.controller.getTextController(branche.id);
    final magasinsDisponibles =
        widget.controller.state.getMagasinsDisponiblesPourSelection();
    final branchesParentPossibles = niveau.numero > 0
        ? widget.controller.state.getBranchesNiveau(niveau.numero - 1)
        : <ChampBrancheFormulaire>[];

    return Container(
      margin: EdgeInsets.only(bottom: 16),
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: branche.isValide ? Colors.green[50] : Colors.grey[50],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: branche.isValide
              ? Colors.green.withOpacity(0.3)
              : branche.messageErreur != null
                  ? Colors.red.withOpacity(0.5)
                  : Colors.grey.withOpacity(0.3),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête de la branche
          Row(
            children: [
              Icon(
                Icons.account_tree_outlined,
                color: niveau.couleur,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                'Branche ${niveau.branches.indexOf(branche) + 1}',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  color: niveau.couleur,
                ),
              ),
              Spacer(),
              if (branche.isValide)
                Icon(Icons.check_circle, color: Colors.green, size: 16),
              SizedBox(width: 8),
              Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: () => widget.controller
                      .supprimerBranche(niveau.numero, branche.id),
                  child: Container(
                    padding: EdgeInsets.all(4),
                    child:
                        Icon(Icons.delete_outline, color: Colors.red, size: 18),
                  ),
                ),
              ),
            ],
          ),

          SizedBox(height: 12),

          // Sélection du magasin
          Text(
            'Sélectionner le magasin :',
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
          SizedBox(height: 8),

          DropdownButtonFormField<String>(
            value: branche.magasinSelectionneId,
            isExpanded: true,
            decoration: InputDecoration(
              hintText: 'Choisir un magasin...',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            items: [
              if (branche.magasinSelectionneId != null)
                DropdownMenuItem<String>(
                  value: branche.magasinSelectionneId,
                  child: Text(
                    _getMagasinNom(branche.magasinSelectionneId!),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ...magasinsDisponibles.map((magasin) => DropdownMenuItem<String>(
                    value: magasin.id,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: _getCouleurTypeMagasin(magasin.type),
                            shape: BoxShape.circle,
                          ),
                        ),
                        SizedBox(width: 8),
                        Flexible(
                          flex: 2,
                          child: Text(
                            magasin.nom,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        SizedBox(width: 4),
                        Flexible(
                          flex: 1,
                          child: Container(
                            padding: EdgeInsets.symmetric(
                                horizontal: 4, vertical: 2),
                            decoration: BoxDecoration(
                              color: _getCouleurTypeMagasin(magasin.type)
                                  .withOpacity(0.1),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              magasin.type,
                              style: TextStyle(
                                fontSize: 10,
                                color: _getCouleurTypeMagasin(magasin.type),
                                fontWeight: FontWeight.w600,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )),
            ],
            onChanged: (magasinId) {
              if (magasinId != null) {
                widget.controller
                    .selectionnerMagasin(niveau.numero, branche.id, magasinId);
              }
            },
          ),

          SizedBox(height: 12),

          // Nom personnalisé
          Text(
            'Nom dans l\'arbre :',
            style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
          ),
          SizedBox(height: 8),

          TextFormField(
            controller: controller,
            decoration: InputDecoration(
              hintText: 'Nom affiché dans l\'arbre...',
              border:
                  OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            ),
            onChanged: (valeur) {
              widget.controller
                  .mettreAJourNomBranche(niveau.numero, branche.id, valeur);
            },
          ),

          // Sélection du parent (si niveau > 0)
          if (niveau.numero > 0) ...[
            SizedBox(height: 12),
            Text(
              'Branche parente :',
              style: TextStyle(fontWeight: FontWeight.w500, fontSize: 14),
            ),
            SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: branche.parentId,
              decoration: InputDecoration(
                hintText: 'Sélectionner le parent...',
                border:
                    OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                contentPadding:
                    EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              items: [
                DropdownMenuItem<String>(
                  value: null,
                  child: Text('Aucun parent (racine du niveau)'),
                ),
                ...branchesParentPossibles.map((parent) =>
                    DropdownMenuItem<String>(
                      value: parent.id,
                      child: Text(
                          parent.nom.isEmpty ? 'Branche sans nom' : parent.nom),
                    )),
              ],
              onChanged: (parentId) {
                widget.controller
                    .definirParent(niveau.numero, branche.id, parentId);
              },
            ),
          ],

          // Message d'erreur
          if (branche.messageErreur != null) ...[
            SizedBox(height: 8),
            Container(
              padding: EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.red[100],
                borderRadius: BorderRadius.circular(4),
              ),
              child: Row(
                children: [
                  Icon(Icons.error_outline, color: Colors.red, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      branche.messageErreur!,
                      style: TextStyle(color: Colors.red[700], fontSize: 12),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Message quand aucune branche
  Widget _buildMessageAucuneBranche(NiveauFormulaire niveau) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.grey[100],
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey[300]!),
      ),
      child: Column(
        children: [
          Icon(Icons.add_circle_outline, size: 32, color: Colors.grey[400]),
          SizedBox(height: 8),
          Text(
            'Aucune branche dans ce niveau',
            style: TextStyle(color: Colors.grey[600], fontSize: 14),
          ),
          SizedBox(height: 4),
          Text(
            'Cliquez sur + pour ajouter une branche',
            style: TextStyle(color: Colors.grey[500], fontSize: 12),
          ),
        ],
      ),
    );
  }

  /// Bouton d'ajout de niveau - CORRIGÉ
  Widget _buildBoutonAjoutNiveau() {
    final state = widget.controller.state;
    final peutAjouter = state.niveaux.length < state.niveauMaximum;

    return Card(
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: peutAjouter ? widget.controller.ajouterNiveau : null,
          borderRadius: BorderRadius.circular(8),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.add_circle_outline,
                  color: peutAjouter ? state.couleurPrincipale : Colors.grey,
                  size: 24,
                ),
                SizedBox(width: 12),
                Text(
                  peutAjouter
                      ? 'Ajouter un niveau (${state.niveaux.length}/${state.niveauMaximum})'
                      : 'Nombre maximum de niveaux atteint',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: peutAjouter ? state.couleurPrincipale : Colors.grey,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Barre d'actions en bas
  Widget _buildBarreActions() {
    final state = widget.controller.state;

    return Container(
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.1),
            blurRadius: 4,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Statut de validation
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      state.isValid ? Icons.check_circle : Icons.error_outline,
                      color: state.isValid ? Colors.green : Colors.red,
                      size: 18,
                    ),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        state.isValid
                            ? 'Formulaire valide'
                            : 'Erreurs à corriger',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: state.isValid ? Colors.green : Colors.red,
                        ),
                      ),
                    ),
                  ],
                ),
                if (state.hasChanges)
                  Text(
                    'Modifications non sauvegardées',
                    style: TextStyle(fontSize: 12, color: Colors.orange[700]),
                  ),
              ],
            ),
          ),

          // Boutons d'action
          OutlinedButton(
            onPressed: widget.onAnnuler,
            child: Text('Annuler'),
          ),

          SizedBox(width: 12),

          OutlinedButton(
            onPressed: widget.controller.reinitialiser,
            child: Text('Réinitialiser'),
          ),

          SizedBox(width: 12),

          ElevatedButton.icon(
            onPressed: state.hasChanges ? _sauvegarder : null,
            icon: Icon(Icons.save, size: 18),
            label: Text('Sauvegarder'),
            style: ElevatedButton.styleFrom(
              backgroundColor: state.couleurPrincipale,
              foregroundColor: Colors.white,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ),
    );
  }

  // ==========================================
  // MÉTHODES UTILITAIRES - CORRIGÉES AVEC NOUVELLES COULEURS
  // ==========================================

  String _getMagasinNom(String magasinId) {
    try {
      var magasin = widget.controller.state.magasinsDisponibles
          .firstWhere((m) => m.id == magasinId);
      return magasin.nom;
    } catch (e) {
      return 'Magasin inconnu';
    }
  }

  /// COULEURS CORRIGÉES SELON LES TYPES DE MAGASINS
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

  void _confirmerSuppressionNiveau(int numeroNiveau) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Supprimer le niveau'),
        content: Text(
            'Êtes-vous sûr de vouloir supprimer ce niveau et toutes ses branches ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              widget.controller.supprimerNiveau(numeroNiveau);
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  Future<void> _sauvegarder() async {
    try {
      bool succes = await widget.controller.sauvegarder();

      if (mounted) {
        if (succes) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Hiérarchie sauvegardée avec succès'),
                ],
              ),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
          widget.onSauvegardeReussie?.call();
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white),
                  SizedBox(width: 8),
                  Text('Erreur lors de la sauvegarde'),
                ],
              ),
              backgroundColor: Colors.red,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error, color: Colors.white),
                SizedBox(width: 8),
                Expanded(
                  child: Text('Erreur: ${e.toString()}'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  void _afficherAide() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.help_outline,
                color: widget.controller.state.couleurPrincipale),
            SizedBox(width: 8),
            Text('Aide - Création d\'Arbre'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildAideEtape(
                  '1', 'Ajoutez des niveaux à votre arbre', Icons.layers),
              _buildAideEtape('2', 'Pour chaque niveau, ajoutez des branches',
                  Icons.account_tree),
              _buildAideEtape('3',
                  'Sélectionnez un magasin pour chaque branche', Icons.store),
              _buildAideEtape(
                  '4', 'Définissez les relations parent-enfant', Icons.link),
              _buildAideEtape('5', 'Sauvegardez votre hiérarchie', Icons.save),
              SizedBox(height: 16),
              Container(
                padding: EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: widget.controller.state.couleurPrincipale
                      .withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info,
                        color: widget.controller.state.couleurPrincipale,
                        size: 16),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Les couleurs indiquent les types de magasins selon le système de votre organisation.',
                        style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Compris'),
          ),
        ],
      ),
    );
  }

  Widget _buildAideEtape(String numero, String description, IconData icone) {
    return Padding(
      padding: EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: widget.controller.state.couleurPrincipale,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Text(
                numero,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(width: 12),
          Icon(icone, size: 16, color: Colors.grey[600]),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              description,
              style: TextStyle(fontSize: 14),
            ),
          ),
        ],
      ),
    );
  }
}
