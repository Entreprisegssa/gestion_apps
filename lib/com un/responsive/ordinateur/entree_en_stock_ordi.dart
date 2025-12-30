import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/gestionnaire_stock.dart';
import 'package:gestion_apps/com%20un/functions/utils.dart';
import 'package:gestion_apps/com%20un/models/model_bon.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/ecran_details_bon_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/formulaire_entree_en_stock_ordi_tablet.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class EntreeEnStockOrdi extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel
  const EntreeEnStockOrdi(
      {super.key, required this.userData, required this.magasinId});

  @override
  State<EntreeEnStockOrdi> createState() => _EntreeEnStockOrdiState();
}

class _EntreeEnStockOrdiState extends State<EntreeEnStockOrdi> {
  final TextEditingController _searchController = TextEditingController();
  final GestionnaireStock _gestionnaireStock = GestionnaireStock();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  String _searchQuery = '';
   EntreeEnStock? _selectedBon;
  String? _currentMagasinId;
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

        _canManageStock = _roleFlags['canManageStock'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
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
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors de la récupération de l\'ID du magasin : $e');
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Impossible de récupérer l\'ID du magasin : $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Filtrer les bons selon la recherche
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

  // Widget pour l'état vide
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
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.blanc,
      body: Row(
        children: [
          // SECTION 1 - Liste des bons (à gauche)
          Expanded(
            flex: 2,
            child: Padding(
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
                ],
              ),
            ),
          ),

          const SizedBox(width: 30),

          // SECTION 2 - Formulaire d'entrée en stock (à droite) ou indicateur de chargement
          Expanded(
            flex: 3,
            child: _isLoading
                ? Center(
                    child: CircularProgressIndicator(color: AppColors.vert),
                  )
                : (_isAdmin || _canManageStock || _isGerant)
                    ? FormulaireEntreeStockOrdi(
                        onBonCreated: (EntreeEnStock nouveauBon) async {
                          // Mettre à jour l'interface
                          setState(() {});

                          // Afficher un message de confirmation
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Bon créé avec succès'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        },
                        userData: widget.userData,
                        magasinId: widget.magasinId,
                      )
                    : Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.no_encryption_gmailerrorred,
                                size: 48, color: Colors.grey[400]),
                            SizedBox(height: 16),
                            Text(
                              'Vous n\'avez pas les permissions nécessaires pour ajouter des bons d\'entrée',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                color: Colors.grey[600],
                              ),
                            ),
                          ],
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  void _showBonDetailsPanel(BuildContext context, EntreeEnStock bon) {
    OverlayEntry? overlayEntry;

    void closePanel() {
      overlayEntry?.remove();
    }

    // Fonction pour supprimer le bon
    Future<void> deleteBon(String magasinId, String bonId) async {
      bool canAdd = _isAdmin || _canManageStock || _isGerant;
      if (!canAdd) {
        _afficherMessagePermission();
        return;
      }
      final success = await _gestionnaireStock.supprimerEntreeEnStock(
          magasinId, bonId,
          userId: _userId, userName: _userName);

      if (success) {
        if (_selectedBon?.numBon == bonId) {
          setState(() => _selectedBon = null);
        }
        setState(() {});

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Bon supprimé avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Échec de la suppression'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }

    overlayEntry = OverlayEntry(
      builder: (context) => GestureDetector(
        behavior: HitTestBehavior.translucent,
        child: Container(
          color: Colors.black.withOpacity(0.3),
          child: Stack(
            children: [
              EcranDetailsBonOrdi(
                entreeStock: bon,
                onClose: closePanel,
              ),
            ],
          ),
        ),
      ),
    );

    Overlay.of(context).insert(overlayEntry);
  }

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
                  // ☝️ IMPORTANT: Sauvegarder le context avant la navigation
                  final BuildContext dialogContext = context;

                  // Fermer la boîte de dialogue
                  Navigator.pop(dialogContext);

                  // Afficher un indicateur de chargement
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text('Suppression en cours...'),
                      duration: Duration(seconds: 2),
                    ),
                  );

                  // Appeler la fonction de suppression
                  final success =
                      await _gestionnaireStock.supprimerEntreeEnStock(
                    _currentMagasinId!, // ID du magasin courant
                    bon.id!, // ID du document
                    userId: _userId,
                    userName: _userName,
                  );

                  // Gérer le résultat de la suppression
                  if (success) {
                    // Si le bon supprimé était sélectionné, le désélectionner
                    if (_selectedBon?.id == bon.id) {
                      setState(() => _selectedBon = null);
                    }

                    // 🔄 FORCER LE RAFRAÎCHISSEMENT DE L'INTERFACE
                    // Le FutureBuilder détectera le changement et rechargera automatiquement
                    setState(() {});

                    // Afficher un message de succès avec un mounted check
                    if (mounted) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('Bon supprimé avec succès'),
                          backgroundColor: Colors.green,
                        ),
                      );
                    }
                  } else {
                    // Afficher un message d'erreur avec un mounted check
                    if (mounted) {
                      ScaffoldMessenger.of(dialogContext).showSnackBar(
                        const SnackBar(
                          content: Text('Échec de la suppression du bon'),
                          backgroundColor: Colors.red,
                        ),
                      );
                    }
                  }
                } catch (e) {
                  // Gérer les exceptions imprévues
                  print('Erreur lors de la suppression: $e');

                  // Vérifier si le widget est toujours actif avant d'utiliser le context
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Erreur: $e'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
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
