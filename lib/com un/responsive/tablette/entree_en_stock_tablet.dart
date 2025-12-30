import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_stock.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/models/model_bon.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/ecran_details_bon_tablet.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/formulaire_entree_en_stock_tablet.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class EntreeEnStockTablet extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const EntreeEnStockTablet(
      {super.key, required this.userData, required this.magasinId});

  @override
  State<EntreeEnStockTablet> createState() => _EntreeEnStockTabletState();
}

class _EntreeEnStockTabletState extends State<EntreeEnStockTablet> {
  final TextEditingController _searchController = TextEditingController();
  final GestionnaireStock _gestionnaireStock = GestionnaireStock();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _searchQuery = '';
  EntreeEnStock? _selectedBon;
  String? _currentMagasinId;
  // 1. Ajouter la variable _isLoading
  bool _isLoading = true;
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageStock = false;
  bool _isGerant = false;
  String _userId = '';
  String _userName = '';

// Ajouter cette méthode pour initialiser les infos utilisateur
  void _initUserInfo() {
    setState(() {
      _userId = widget.userData['userId'] ?? '';
      _userName = widget.userData['nom'] ?? 'Utilisateur';
    });
  }

  @override
  void initState() {
    super.initState();
    _loadCurrentMagasinId();
    _verifierRole();
    _initUserInfo();
  }

  Future<void> _loadCurrentMagasinId() async {
    try {
      // Récupérer l'utilisateur actuel
      firebase_auth.User? currentUser =
          firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) return;

      // Récupérer les données de l'utilisateur depuis Firestore
      DocumentSnapshot userDoc =
          await _firestore.collection('appsusers').doc(currentUser.uid).get();

      // Convertir le document en Map
      Map<String, dynamic> userData = userDoc.data() as Map<String, dynamic>;

      // Utiliser la méthode utilitaire pour obtenir l'ID du magasin
      setState(() {
        _currentMagasinId = Utils.getUserMagasinId(userData);
        _isLoading = false; // Ajouter cette ligne
      });
    } catch (e) {
      print('Erreur lors de la récupération de l\'ID du magasin : $e');
      setState(() {
        _isLoading = false; // Ajouter cette ligne
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible de récupérer l\'ID du magasin : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Vérifier le rôle de l'utilisateur et ses permissions
  void _verifierRole() async {
    try {
      // Récupérer le profil de l'utilisateur connecté
      var profilResult = await _profilService.getCurrentUserProfile();

      if (profilResult['success'] &&
          profilResult['data'] != null &&
          profilResult['data']['roleFlags'] != null) {
        _roleFlags = Map<String, bool>.from(profilResult['data']['roleFlags']);
      } else {
        // Valeurs par défaut si impossible d'obtenir les roleFlags
        _roleFlags = {
          'isAdmin': false,
          // 'isControleur': false,
          'canManageStock': false,
          'isGerant': false,
        };
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        // _isControleur = _roleFlags['isControleur'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;

        _canManageStock = _roleFlags['canManageStock'] ?? false;
      });
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
    }
  }

  // Afficher un message quand l'utilisateur n'a pas la permission
  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content:
            Text('Vous n\'avez pas les droits pour effectuer cette action'),
        backgroundColor: Colors.red,
      ),
    );
  }

// 2. Ajouter la méthode _buildEmptyState
  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.receipt_long_outlined,
            size: 64,
            color: Colors.grey.shade400,
          ),
          const SizedBox(height: 16),
          Text(
            'Aucun bon d\'entrée trouvé',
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
                : 'Ajoutez des bons d\'entrée pour les voir ici',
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

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Filtrer les bons selon la recherche
  Future<List<EntreeEnStock>> _getBonsFiltered() async {
    // Vérifier si un magasin est sélectionné
    if (_currentMagasinId == null) {
      return [];
    }

    final bons = await _gestionnaireStock
        .recupererEntreesEnStockParMagasin(_currentMagasinId!);

    if (_searchQuery.isEmpty) {
      return bons;
    }

    final query = _searchQuery.toLowerCase();
    return bons.where((bon) {
      // Cast et vérification en une seule étape
      if (bon is EntreeEnStock) {
        final numBon = bon.numBon?.toLowerCase() ?? '';
        final fournisseur = bon.fournisseur?.toLowerCase() ?? '';

        return numBon.contains(query) || fournisseur.contains(query);
      }
      return false;
    }).toList();
  }

  // Formater la date pour l'affichage
  String _formatDate(DateTime dateTime) {
    return DateFormat('dd/MM/yyyy').format(dateTime);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Titre de la section
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "BONS D'ENTRÉE EN STOCK",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.gris,
                  ),
                ),

                // Compteur de bons
                FutureBuilder<List<EntreeEnStock>>(
                  future: _getBonsFiltered(),
                  builder: (context, snapshot) {
                    if (snapshot.hasData) {
                      return Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.vert.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          '${snapshot.data!.length} bon(s) trouvé(s)',
                          style: const TextStyle(
                            color: AppColors.vert,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      );
                    }
                    return const SizedBox();
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Champ de recherche
            ModelChampsDeRecherche(
              controller: _searchController,
              hintText: 'Rechercher un bon par numéro ou fournisseur...',
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),

            const SizedBox(height: 16),

            // Liste des bons
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  color: AppColors.gris.withOpacity(0.04),
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.vert.withOpacity(0.09),
                      spreadRadius: 2,
                      blurRadius: 2,
                      offset: const Offset(0, 0),
                    ),
                  ],
                ),
                child: FutureBuilder<List<EntreeEnStock>>(
                  future: _getBonsFiltered(),
                  builder: (context, snapshot) {
                    if (_isLoading) {
                      return _buildEmptyState(); // Utiliser l'état vide au lieu du CircularProgressIndicator
                    }

                    if (snapshot.hasError) {
                      return Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.error_outline,
                              size: 64,
                              color: Colors.grey.shade400,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Erreur lors du chargement',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      );
                    }

                    if (!snapshot.hasData || snapshot.data!.isEmpty) {
                      return _buildEmptyState();
                    }

                    return ListView.builder(
                      padding: const EdgeInsets.all(16),
                      itemCount: snapshot.data!.length,
                      itemBuilder: (context, index) {
                        final bon = snapshot.data![index];
                        final dateFormatted =
                            _formatDate(bon.dateLivraison.toDate());

                        return ModelBon(
                          numero: bon.numBon,
                          date: dateFormatted,
                          onTap: () {
                            setState(() {
                              _selectedBon = bon;
                            });
                          },
                          onMenuTap: (action) {
                            if (action == 'show') {
                              _showBonDetailsPanel(context, bon);
                            } else if (action == 'delete') {
                              _showDeleteConfirmation(context, bon);
                            }
                          },
                          tooltip: 'Options du bon',
                          fournisseur: bon.fournisseur,
                        );
                      },
                    );
                  },
                ),
              ),
            ),

            // Bouton pour ajouter un nouveau bon
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              height: 45,
              child: ElevatedButton.icon(
                onPressed: () {
                  bool canAdd = _isAdmin || _canManageStock || _isGerant;
                  if (!canAdd) {
                    _afficherMessagePermission();
                    return;
                  }
                  setState(() {
                    _selectedBon = null;
                  });

                  // Naviguer vers l'écran de formulaire
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => FormulaireEntreeEnStockTablet(
                        onBonCreated: (EntreeEnStock nouveauBon) async {
                          // Mettre à jour l'interface
                          setState(() {});
                        },
                        userData: widget.userData,
                        magasinId: widget.magasinId,
                      ),
                    ),
                  );
                },
                icon: const Icon(
                  Icons.add_circle_outline,
                  color: Colors.white,
                ),
                label: const Text(
                  'NOUVEAU BON',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.vert,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showBonDetailsPanel(BuildContext context, EntreeEnStock bon) {
    OverlayEntry? overlayEntry;

    void closePanel() {
      overlayEntry?.remove();
    }

    overlayEntry = OverlayEntry(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        onTap: () {
          // Fermer le panneau lors d'un clic en dehors du contenu
          closePanel();
        },
        child: Container(
          color: Colors.black.withOpacity(0.3),
          child: Stack(
            children: [
              // Arrêter la propagation du tap dans le contenu
              GestureDetector(
                onTap:
                    () {}, // Empêche la fermeture lors d'un clic sur le contenu
                child: EcranDetailsBonTablet(
                  entreeStock: bon,
                  onClose: closePanel,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    Overlay.of(context).insert(overlayEntry);
  }

  // Dialogue de confirmation de suppression
  // Dialogue de confirmation de suppression
  void _showDeleteConfirmation(BuildContext context, EntreeEnStock bon) {
    bool canAdd = _isAdmin || _canManageStock || _isGerant;
    if (!canAdd) {
      _afficherMessagePermission();
      return;
    }
    // Vérifier si l'ID du magasin est disponible
    if (_currentMagasinId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content:
              Text('Impossible de supprimer: ID du magasin non disponible'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Vérifier si l'ID du document est disponible
    if (bon.id == null || bon.id!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de supprimer: ID du bon non disponible'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          backgroundColor: AppColors.blanc,
          title: const Text(
            'Supprimer le bon',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: AppColors.gris,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_forever_outlined,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Êtes-vous sûr de vouloir supprimer le bon n° ${bon.numBon} ?',
                style: const TextStyle(fontSize: 16, color: AppColors.gris),
              ),
              const SizedBox(height: 8),
              const Text(
                'Cette action est irréversible.',
                style: TextStyle(
                  color: Colors.red,
                  fontStyle: FontStyle.italic,
                  fontSize: 13,
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              style: TextButton.styleFrom(
                backgroundColor: Colors.grey[200],
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
              child: const Text(
                'ANNULER',
                style: TextStyle(
                    color: AppColors.gris, fontWeight: FontWeight.bold),
              ),
            ),
            ElevatedButton.icon(
              onPressed: () async {
                try {
                  // Fermer la boîte de dialogue
                  Navigator.pop(context);

                  // Afficher un indicateur de chargement
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Suppression en cours...'),
                      duration: Duration(seconds: 2),
                    ),
                  );

                  // Appeler la fonction de suppression avec l'ID du magasin courant et l'ID du document
                  final success =
                      await _gestionnaireStock.supprimerEntreeEnStock(
                    _currentMagasinId!, // ID du magasin courant
                    bon.id!,
                    userId: _userId,
                    userName: _userName, //// ID du document (et non pas numBon)
                  );

                  // Gérer le résultat de la suppression
                  if (success) {
                    // Si le bon supprimé était sélectionné, le désélectionner
                    if (_selectedBon?.id == bon.id) {
                      setState(() => _selectedBon = null);
                    }

                    // Rafraîchir l'interface
                    setState(() {});

                    // Afficher un message de succès
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Bon supprimé avec succès'),
                        backgroundColor: Colors.green,
                      ),
                    );
                  } else {
                    // Afficher un message d'erreur
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Échec de la suppression du bon'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                } catch (e) {
                  // Gérer les exceptions imprévues
                  print('Erreur lors de la suppression: $e');
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Erreur: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              icon: const Icon(Icons.delete_outline,
                  color: Colors.white, size: 18),
              label: const Text(
                'SUPPRIMER',
                style:
                    TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              ),
            ),
          ],
        );
      },
    );
  }
}
