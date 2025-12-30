import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_fournisseurs.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_fournisseur.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/ajouter_fournisseur_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/modifier_fournisseur_ordi.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionFournisseursOrdi extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const GestionFournisseursOrdi(
      {super.key, required this.userData, required this.magasinId});

  @override
  State<GestionFournisseursOrdi> createState() =>
      _GestionFournisseursOrdiState();
}

class _GestionFournisseursOrdiState extends State<GestionFournisseursOrdi> {
  // Contrôleur pour la recherche
  final TextEditingController _searchController = TextEditingController();

  // États pour les filtres et la recherche
  String _selectedFilter = 'Tous';
  String _searchQuery = '';
  bool _isLoading = true;
  List<Fournisseur> _fournisseurs = [];
  List<Fournisseur> _filteredFournisseurs = [];
  int _nombreTotal = 0;

  String _storeName = '';
  String _userId = '';
  String _userName = '';

// Ajouter cette méthode pour initialiser les infos utilisateur
  void _initUserInfo() {
    setState(() {
      _storeName = widget.userData['store'] ?? 'Magasin';
      _userId = widget.userData['userId'] ?? '';
      _userName = widget.userData['nom'] ?? 'Utilisateur';
    });
  }

  // Instance du service fournisseur
  final FournisseurService _fournisseurService = FournisseurService();

  @override
  void initState() {
    super.initState();
    _chargerFournisseurs();
    _initUserInfo();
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
        _nombreTotal = fournisseurs.length;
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
      body: Row(
        children: [
          // Partie gauche - Liste des fournisseurs (3/7 de l'écran)
          Expanded(
            flex: 3,
            child: Padding(
              padding: const EdgeInsets.only(left: 10, bottom: 10, top: 10),
              child: Container(
                decoration: BoxDecoration(
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.vert.withOpacity(0.09),
                      spreadRadius: 5,
                      blurRadius: 2,
                      offset: const Offset(0, 0),
                    ),
                  ],
                  color: AppColors.gris.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: _buildFournisseursList(),
              ),
            ),
          ),

          // Séparateur vertical
          Container(
            width: 60,
          ),

          // Partie droite - Formulaire d'ajout (4/7 de l'écran)
          Expanded(
            flex: 4,
            child: Padding(
              padding: const EdgeInsets.only(right: 10, bottom: 10, top: 10),
              child: Align(
                alignment: Alignment.topCenter,
                child: Container(
                  decoration: BoxDecoration(
                    boxShadow: [
                      BoxShadow(
                        color: Colors.green.withOpacity(0.09),
                        spreadRadius: 5,
                        blurRadius: 2,
                        offset: const Offset(0, 0),
                      ),
                    ],
                    color: AppColors.gris.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  // Utilisation du formulaire externalisé
                  child: FormulaireAjoutFournisseur(
                    onFournisseurSaved: _handleFournisseurSaved,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Widget de la liste des fournisseurs
  Widget _buildFournisseursList() {
    return Column(
      children: [
        // En-tête avec titre
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              const Text(
                'GESTION DES FOURNISSEURS',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.gris,
                ),
              ),
              const Spacer(),
              // Badge avec le nombre total de fournisseurs
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.vert.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$_nombreTotal fournisseurs',
                  style: const TextStyle(
                    color: AppColors.vert,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),

        // Champ de recherche
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: ModelChampsDeRecherche(
            controller: _searchController,
            hintText: 'Rechercher un fournisseur ...',
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
                _appliquerFiltres();
              });
            },
          ),
        ),
        // Nouveau: Widget de filtrage
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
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
          child: (_filteredFournisseurs.isEmpty
              ? _buildEmptyState()
              : RefreshIndicator(
                  onRefresh: _chargerFournisseurs,
                  color: AppColors.orange,
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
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
                          numero: fournisseur.contact,
                          pays: fournisseur.pays,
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
                        ),
                      );
                    },
                  ),
                )),
        ),
      ],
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

  // Gérer l'enregistrement d'un nouveau fournisseur
  Future<void> _handleFournisseurSaved(
      Map<String, dynamic> fournisseurData) async {
    try {
      // Créer un nouvel objet Fournisseur
      final String newId = 'f${DateTime.now().millisecondsSinceEpoch}';
      final nouveauFournisseur = Fournisseur(
        idFournisseur: newId,
        nomFournisseur: fournisseurData['nom'] ?? '',
        photoUrl: '', // Laisser vide pour le moment (pas de Storage)
        contact: fournisseurData['contact'] ?? '',
        pays: fournisseurData['pays'] ?? '',
        isActive: true,
      );

      // Ajouter le fournisseur à Firestore
      await _fournisseurService.ajouterFournisseur(nouveauFournisseur,
          storeId: widget.magasinId,
          storeName: _storeName,
          userId: _userId,
          userName: _userName);

      // Rafraîchir la liste des fournisseurs
      await _chargerFournisseurs();

      // Afficher un message de confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fournisseur ajouté avec succès'),
          backgroundColor: Colors.green,
        ),
      );
    } catch (e) {
      _afficherErreur("Erreur lors de l'ajout du fournisseur: $e");
    }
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
              Icons.access_time_outlined,
              'Activité',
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
      pageBuilder: (dialogContext, animation1, animation2) {
        return Stack(
          children: [
            // Fond transparent cliquable pour fermer
            GestureDetector(
              onTap: () {
                Navigator.pop(dialogContext);
              },
              child: Container(
                color: Colors.transparent,
              ),
            ),
            // Le panneau de modification
            ModifierFournisseurOrdi(
              fournisseur: fournisseur,
              onModified: (fournisseurModifie) async {
                // Fermer le dialogue d'abord
                Navigator.pop(dialogContext);

                // Attendre un instant pour s'assurer que le dialogue est fermé
                await Future.delayed(const Duration(milliseconds: 200));

                if (!mounted) return;

                // Stocker temporairement le context du scaffold
                final scaffoldMessenger = ScaffoldMessenger.of(context);

                // Mettre à jour le fournisseur de façon asynchrone
                _fournisseurService
                    .mettreAJourFournisseur(fournisseurModifie,
                        storeId: widget.magasinId, storeName: _storeName)
                    .then((_) {
                  // Rafraîchir la liste
                  _chargerFournisseurs().then((_) {
                    // Afficher le SnackBar après que tout soit terminé
                    scaffoldMessenger.showSnackBar(
                      SnackBar(
                        content: Text(
                            '${fournisseur.nomFournisseur} a été mis à jour'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  });
                }).catchError((e) {
                  // En cas d'erreur, afficher un message d'erreur
                  scaffoldMessenger.showSnackBar(
                    SnackBar(
                      content: Text('Erreur lors de la mise à jour: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                });
              },
              onClose: () {
                Navigator.pop(dialogContext);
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
          fournisseur.idFournisseur, !fournisseur.isActive,
          nomFournisseur: fournisseur.nomFournisseur,
          storeId: widget.magasinId,
          storeName: _storeName,
          userId: _userId,
          userName: _userName);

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

  Future<void> _updateFournisseur(Fournisseur fournisseurModifie) async {
    try {
      // Afficher un indicateur de chargement
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (BuildContext context) {
          return const AlertDialog(
            content: SizedBox(
              height: 100,
              child: Center(
                child: CircularProgressIndicator(),
              ),
            ),
          );
        },
      );

      // Mettre à jour le fournisseur dans Firestore
      await _fournisseurService.mettreAJourFournisseur(fournisseurModifie,
          storeId: widget.magasinId,
          storeName: _storeName,
          userId: _userId,
          userName: _userName);

      // Rafraîchir la liste
      await _chargerFournisseurs();

      // Fermer l'indicateur de chargement
      if (mounted) {
        Navigator.pop(context);

        // Afficher un message de succès
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('${fournisseurModifie.nomFournisseur} a été mis à jour'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      // Fermer l'indicateur de chargement en cas d'erreur
      if (mounted) {
        Navigator.pop(context);
        _afficherErreur("Erreur lors de la mise à jour: $e");
      }
    }
  }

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
                      final success =
                          await _fournisseurService.supprimerFournisseur(
                              fournisseur.idFournisseur,
                              fournisseur.nomFournisseur,
                              storeId: widget.magasinId,
                              storeName: _storeName,
                              userId: _userId,
                              userName: _userName);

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
}
