import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_fournisseurs.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_fournisseur.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/ajouter_fournisseur_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/modifier_fournisseur_tablet.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionFournisseursTablet extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const GestionFournisseursTablet(
      {super.key, required this.userData, required this.magasinId});

  @override
  State<GestionFournisseursTablet> createState() =>
      _GestionFournisseursTabletState();
}

class _GestionFournisseursTabletState extends State<GestionFournisseursTablet> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedFilter = 'Tous';
  String _searchQuery = '';
  bool _isLoading = true;
  List<Fournisseur> _fournisseurs = [];
  List<Fournisseur> _filteredFournisseurs = [];

  // Instance du service Firebase
  final FournisseurService _fournisseurService = FournisseurService();

  @override
  void initState() {
    super.initState();
    _chargerFournisseurs();
  }

  // Charger les fournisseurs depuis Firestore
  Future<void> _chargerFournisseurs() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final fournisseurs = await _fournisseurService.getTousLesFournisseurs();
      setState(() {
        _fournisseurs = fournisseurs;
        _appliquerFiltres();
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      _afficherErreur("Erreur lors du chargement des fournisseurs: $e");
    }
  }

  // Appliquer les filtres (recherche et catégorie)
  void _appliquerFiltres() {
    List<Fournisseur> tempList = List.from(_fournisseurs);

    // Appliquer le filtre de recherche
    if (_searchQuery.isNotEmpty) {
      tempList = tempList.where((fournisseur) {
        return fournisseur.nomFournisseur
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()) ||
            fournisseur.contact
                .toLowerCase()
                .contains(_searchQuery.toLowerCase()) ||
            fournisseur.pays.toLowerCase().contains(_searchQuery.toLowerCase());
      }).toList();
    }

    // Appliquer le filtre de catégorie
    switch (_selectedFilter) {
      case 'Actifs':
        tempList = tempList.where((f) => f.isActive).toList();
        break;
      case 'Inactifs':
        tempList = tempList.where((f) => !f.isActive).toList();
        break;
    }

    setState(() {
      _filteredFournisseurs = tempList;
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // En-tête avec recherche
            _buildHeaderWithSearch(),

            const SizedBox(height: 16),

            // Filtres
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: ListeDesFiltres(
                options: const ['Tous', 'Actifs', 'Inactifs'],
                selectedOption: _selectedFilter,
                onOptionSelected: (filter) {
                  setState(() {
                    _selectedFilter = filter;
                    _appliquerFiltres();
                  });
                },
              ),
            ),

            // Liste des fournisseurs
            Expanded(
              child: _buildFournisseursList(),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddFournisseurScreen,
        backgroundColor: AppColors.orange,
        child: const Icon(Icons.add_business, color: Colors.white),
      ),
    );
  }

  // Entête avec le champ de recherche
  Widget _buildHeaderWithSearch() {
    return Row(
      children: [
        // Titre de la page
        const Padding(
          padding: EdgeInsets.only(right: 16.0),
          child: Text(
            'FOURNISSEURS',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.gris,
            ),
          ),
        ),

        // Champ de recherche
        Expanded(
          child: ModelChampsDeRecherche(
            controller: _searchController,
            hintText: 'Rechercher un fournisseur...',
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
                _appliquerFiltres();
              });
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFournisseursList() {
    if (_filteredFournisseurs.isEmpty) {
      return _buildEmptyState();
    }

    return RefreshIndicator(
      onRefresh: _chargerFournisseurs,
      color: AppColors.orange,
      child: ListView.builder(
        padding: const EdgeInsets.only(top: 8),
        itemCount: _filteredFournisseurs.length,
        itemBuilder: (context, index) {
          final fournisseur = _filteredFournisseurs[index];
          return Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: ModelFournisseur(
              nom: fournisseur.nomFournisseur,
              logoUrl: fournisseur.photoUrl.isEmpty
                  ? 'assets/images/default_supplier.png'
                  : fournisseur.photoUrl,
              pays: fournisseur.pays,
              numero: fournisseur.contact,
              estActif: fournisseur.isActive,
              onTap: () {
                _showFournisseurDetails(fournisseur);
              },
              onMenuTap: (action) {
                if (action == 'modifier') {
                  _showModifierFournisseur(fournisseur);
                } else if (action == 'changer_statut') {
                  _toggleFournisseurStatus(fournisseur);
                } else if (action == 'supprimer') {
                  _showDeleteConfirmation(fournisseur);
                }
              },
              height: 100.0, // Hauteur adaptée pour tablette
            ),
          );
        },
      ),
    );
  }

  // État vide (aucun fournisseur trouvé)
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.business_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun fournisseur trouvé',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w500,
              color: Colors.grey.shade600,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _searchQuery.isNotEmpty
                ? 'Essayez avec d\'autres termes de recherche'
                : 'Ajoutez des fournisseurs pour les voir ici',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey.shade500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  // Afficher un message d'erreur
  void _afficherErreur(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 5),
      ),
    );
  }

  // Afficher les détails d'un fournisseur
  void _showFournisseurDetails(Fournisseur fournisseur) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        titlePadding: EdgeInsets.zero,
        title: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.gris.withOpacity(0.05),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(12),
              topRight: Radius.circular(12),
            ),
          ),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: Colors.grey.shade200,
                child: const Icon(Icons.business, size: 20, color: Colors.grey),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      fournisseur.nomFournisseur,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                        color: AppColors.gris,
                      ),
                    ),
                    Text(
                      'ID: ${fournisseur.idFournisseur}',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: fournisseur.isActive ? Colors.green : Colors.red,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  fournisseur.isActive ? 'Actif' : 'Inactif',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _detailRow(
              Icons.call_outlined,
              'Contact',
              fournisseur.contact,
              Colors.blue,
            ),
            const SizedBox(height: 12),
            _detailRow(
              Icons.location_on_outlined,
              'Pays',
              fournisseur.pays,
              Colors.orange,
            ),
            const SizedBox(height: 12),
            _detailRow(
              Icons.business_outlined,
              'Statut',
              fournisseur.isActive
                  ? 'Fournisseur actif'
                  : 'Fournisseur inactif',
              Colors.blueGrey,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text('FERMER'),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.gris,
            ),
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // Fonction pour créer une rangée d'informations détaillées
  Widget _detailRow(
      IconData icon, String label, String value, Color iconColor) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(
            icon,
            color: iconColor,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey.shade600,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.gris,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // Afficher le panneau de modification
  void _showModifierFournisseur(Fournisseur fournisseur) {
    showGeneralDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.5),
      barrierDismissible: true,
      barrierLabel: 'Modifier fournisseur',
      pageBuilder: (context, animation1, animation2) {
        return Stack(
          children: [
            // Fond transparent cliquable pour fermer
            GestureDetector(
              onTap: () {
                Navigator.pop(context);
              },
              child: Container(
                color: Colors.transparent,
              ),
            ),
            // Le panneau de modification
            ModifierFournisseurTablet(
              fournisseur: fournisseur,
              onModified: (fournisseurModifie) async {
                // Fermer le dialogue
                Navigator.pop(context);

                try {
                  // Mettre à jour le fournisseur dans Firestore
                  await _fournisseurService
                      .mettreAJourFournisseur(fournisseurModifie);

                  // Rafraîchir la liste
                  await _chargerFournisseurs();

                  // Afficher un message de confirmation
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                          '${fournisseur.nomFournisseur} a été mis à jour'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } catch (e) {
                  // Afficher un message d'erreur
                  _afficherErreur("Erreur lors de la mise à jour: $e");
                }
              },
              onClose: () {
                Navigator.pop(context);
              },
            ),
          ],
        );
      },
    );
  }

  // Méthode pour changer l'état actif/inactif d'un fournisseur
  Future<void> _toggleFournisseurStatus(Fournisseur fournisseur) async {
    try {
      // Mise à jour du statut avec Firebase
      await _fournisseurService.changerStatutFournisseur(
          fournisseur.idFournisseur, !fournisseur.isActive);

      // Rafraîchir la liste des fournisseurs
      await _chargerFournisseurs();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
              'Statut de ${fournisseur.nomFournisseur} mis à jour : ${!fournisseur.isActive ? 'Actif' : 'Inactif'}'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _afficherErreur("Erreur lors du changement de statut: $e");
    }
  }

  // Méthode pour supprimer un fournisseur
  // Méthode pour supprimer un fournisseur
  void _showDeleteConfirmation(Fournisseur fournisseur) {
    final scaffoldContext = context;
    final nomFournisseur = fournisseur.nomFournisseur;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Supprimer le fournisseur',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icône d'avertissement
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: Colors.red.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.delete_forever_outlined,
                color: Colors.red,
                size: 35,
              ),
            ),

            const SizedBox(height: 16),

            // Message de confirmation
            Text(
              'Êtes-vous sûr de vouloir supprimer ${fournisseur.nomFournisseur} ?',
              style: const TextStyle(
                fontSize: 15,
                color: AppColors.gris,
              ),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 8),

            // Texte d'avertissement
            const Text(
              'Cette action est irréversible.',
              style: TextStyle(
                color: Colors.red,
                fontStyle: FontStyle.italic,
                fontSize: 12,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Bouton Annuler
              Expanded(
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(context);
                  },
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'ANNULER',
                    style: TextStyle(
                      color: AppColors.gris,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 12),

              // Bouton Supprimer
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Fermer la boîte de dialogue immédiatement
                    Navigator.pop(context); // Utilisez le context de builder

                    try {
                      // Supprimer le fournisseur
                      final success = await _fournisseurService
                          .supprimerFournisseur(fournisseur.idFournisseur, widget.magasinId);

                      // Utiliser le contexte du Scaffold pour le SnackBar
                      if (success) {
                        // Rafraîchir la liste après un court délai
                        await Future.delayed(const Duration(milliseconds: 100));
                        if (mounted) {
                          await _chargerFournisseurs();

                          // Utiliser le contexte externe pour le SnackBar
                          ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                            SnackBar(
                              content: Text('$nomFournisseur a été supprimé'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        }
                      }
                    } catch (e) {
                      print("Exception détaillée: $e");
                      // Utiliser le contexte externe pour l'erreur
                      if (mounted) {
                        ScaffoldMessenger.of(scaffoldContext).showSnackBar(
                          SnackBar(
                            content: Text(
                                "Erreur: La suppression a réussi mais un problème est survenu lors de l'actualisation"),
                            backgroundColor: Colors.orange,
                          ),
                        );

                        // Forcer l'actualisation
                        await _chargerFournisseurs();
                      }
                    }
                  },
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.white, size: 16),
                  label: const Text(
                    'SUPPRIMER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12.0,
                      vertical: 8.0,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12.0),
        ),
      ),
    );
  }

  void _navigateToAddFournisseurScreen() {
    // Capturer le contexte du Scaffold AVANT la navigation
    final scaffoldContext = ScaffoldMessenger.of(context);

    Navigator.push(
      context,
      MaterialPageRoute(
           builder: (context) => AjouterFournisseurTablet(
                onFournisseurAdded: (fournisseurData) async {
                  try {
                    // Créer un nouvel objet Fournisseur
                    final nouveauFournisseur = Fournisseur(
                      idFournisseur:
                          'f${DateTime.now().millisecondsSinceEpoch}',
                      nomFournisseur: fournisseurData['nom'] ?? '',
                      photoUrl: fournisseurData['photoUrl'] ?? '',
                      contact: fournisseurData['contact'] ?? '',
                      pays: fournisseurData['pays'] ?? '',
                      isActive: true,
                    );

                    // Ajouter le fournisseur à Firestore
                    await _fournisseurService
                        .ajouterFournisseur(nouveauFournisseur);

                    // Rafraîchir la liste des fournisseurs si encore monté
                    if (mounted) {
                      await _chargerFournisseurs();
                    }

                    // Utiliser le contexte capturé pour afficher le message
                    scaffoldContext.showSnackBar(
                      const SnackBar(
                        content: Text('Fournisseur ajouté avec succès'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } catch (e) {
                    // Utiliser le contexte capturé pour l'erreur aussi
                    scaffoldContext.showSnackBar(
                      SnackBar(
                        content:
                            Text("Erreur lors de l'ajout du fournisseur: $e"),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                },
              )),
    );
  }
}
