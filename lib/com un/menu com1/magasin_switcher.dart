import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/variable/couleur.dart';

class MagasinSwitcher extends StatefulWidget {
  final Function? onMagasinChanged;

  const MagasinSwitcher({Key? key, this.onMagasinChanged}) : super(key: key);

  @override
  State<MagasinSwitcher> createState() => _MagasinSwitcherState();
}

class _MagasinSwitcherState extends State<MagasinSwitcher> {
  final ProfilService _profilService = ProfilService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Types de magasins de vente autorisés
  static const List<String> _typesMagasinsVente = [
    'Magasin Principal',
    'Magasin Central',
    'Sous magasin',
  ];

  bool _isLoading = true;
  String _currentMagasinId = '';
  String _currentMagasinName = 'Aucun magasin';
  List<Map<String, dynamic>> _magasins = [];
  Map<String, bool> _userPermissions = {};
  String _userId = '';
  bool _hasNoMagasins = false; // Nouveau flag pour gérer l'absence de magasins

  @override
  void initState() {
    super.initState();
    _loadUserAndMagasins();
  }

  // Charger le profil de l'utilisateur et les magasins de vente uniquement
  Future<void> _loadUserAndMagasins() async {
    setState(() {
      _isLoading = true;
      _hasNoMagasins = false;
    });

    try {
      // Récupérer l'identifiant de l'utilisateur actuel
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        setState(() {
          _isLoading = false;
        });
        return;
      }

      _userId = currentUser.uid;

      // Récupérer le profil de l'utilisateur
      final result = await _profilService.getCurrentUserProfile();

      if (result['success']) {
        final profileData = result['data'];

        // Récupérer les permissions
        _userPermissions = Map<String, bool>.from(profileData['roleFlags']);

        // Vérifier si l'utilisateur est admin, super utilisateur interne, ou contrôleur
        if (!_userPermissions['isAdmin']! &&
            !_userPermissions['isInterneSuper']! &&
            !_userPermissions['isControleur']!) {
          setState(() {
            _isLoading = false;
          });
          return;
        }

        // Récupérer le magasin actuel de l'utilisateur
        final userData = profileData['raw'];
        _currentMagasinId = userData['magasinId'] ?? '';

        // Charger UNIQUEMENT les magasins de vente actifs
        QuerySnapshot magasinsSnapshot = await _firestore
            .collection('magasins')
            .where('actif', isEqualTo: true)
            .where('typeMagasin', whereIn: _typesMagasinsVente)
            .orderBy('dateCreation', descending: true)
            .get();

        _magasins = [];
        bool currentMagasinFound = false;

        // Vérifier s'il y a des magasins de vente disponibles
        if (magasinsSnapshot.docs.isEmpty) {
          setState(() {
            _hasNoMagasins = true;
            _currentMagasinName = 'Aucun magasin';
            _currentMagasinId = '';
          });
        } else {
          for (var doc in magasinsSnapshot.docs) {
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

            // Vérifier que le type de magasin est bien dans notre liste autorisée
            String typeMagasin = data['typeMagasin'] ?? '';
            if (!_typesMagasinsVente.contains(typeMagasin)) {
              continue; // Passer au suivant si ce n'est pas un magasin de vente
            }

            _magasins.add({
              'id': doc.id,
              'nom': data['nom'] ?? 'Magasin sans nom',
              'ville': data['ville'] ?? 'Sans localité',
              'type': typeMagasin,
            });

            // Si c'est le magasin actuel, mettre à jour le nom
            if (doc.id == _currentMagasinId) {
              _currentMagasinName = data['nom'] ?? 'Magasin sans nom';
              currentMagasinFound = true;
            }
          }

          // Si le magasin actuel n'existe plus dans les magasins de vente actifs
          // ou n'est pas un magasin de vente
          if (!currentMagasinFound && _currentMagasinId.isNotEmpty) {
            // Vérifier si le magasin actuel existe mais n'est pas un magasin de vente
            DocumentSnapshot currentMagasinDoc = await _firestore
                .collection('magasins')
                .doc(_currentMagasinId)
                .get();

            if (currentMagasinDoc.exists) {
              Map<String, dynamic> currentMagasinData =
                  currentMagasinDoc.data() as Map<String, dynamic>;
              String currentMagasinType =
                  currentMagasinData['typeMagasin'] ?? '';

              if (_typesMagasinsVente.contains(currentMagasinType)) {
                _currentMagasinName = 'Magasin inactif';
              } else {
                _currentMagasinName =
                    'Magasin non autorisé (${currentMagasinType})';
              }
            } else {
              _currentMagasinName = 'Magasin supprimé';
            }
          }
        }
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      setState(() {
        _hasNoMagasins = true;
        _currentMagasinName = 'Erreur de chargement';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Méthode pour changer de magasin
  // Méthode pour changer de magasin
  Future<void> _changeMagasin(String magasinId, String magasinName) async {
    if (_currentMagasinId == magasinId) {
      return; // Ne rien faire si c'est déjà le magasin actuel
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Vérifier que le magasin sélectionné est bien un magasin de vente
      DocumentSnapshot magasinDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .get();

      if (!magasinDoc.exists) {
        throw Exception('Le magasin sélectionné n\'existe pas');
      }

      Map<String, dynamic> magasinData =
          magasinDoc.data() as Map<String, dynamic>;
      String typeMagasin = magasinData['typeMagasin'] ?? '';

      if (!_typesMagasinsVente.contains(typeMagasin)) {
        throw Exception(
          'Le magasin sélectionné n\'est pas un magasin de vente autorisé',
        );
      }

      // Mise à jour du document utilisateur
      await _firestore.collection('appsusers').doc(_userId).update({
        'magasinId': magasinId,
        'currentMagasinId': magasinId,
        'isAffectedToMagasin': true,
        'updatedAt': FieldValue.serverTimestamp(),
        'userId': _userId,
      });

      // Mise à jour des listes d'employés des magasins
      if (_currentMagasinId.isNotEmpty) {
        // Supprimer l'utilisateur de l'ancien magasin
        final oldMagasinDoc = await _firestore
            .collection('magasins')
            .doc(_currentMagasinId)
            .get();
        if (oldMagasinDoc.exists) {
          final oldMagasinData = oldMagasinDoc.data() as Map<String, dynamic>;
          List<String> employes = List<String>.from(
            oldMagasinData['employes'] ?? [],
          );

          if (employes.contains(_userId)) {
            employes.remove(_userId);
            await _firestore
                .collection('magasins')
                .doc(_currentMagasinId)
                .update({
                  'employes': employes,
                  'nombreEmployes': employes.length,
                  'updatedAt': FieldValue.serverTimestamp(),
                });
          }
        }
      }

      // Ajouter l'utilisateur au nouveau magasin
      final newMagasinDoc = await _firestore
          .collection('magasins')
          .doc(magasinId)
          .get();
      if (newMagasinDoc.exists) {
        final newMagasinData = newMagasinDoc.data() as Map<String, dynamic>;
        List<String> employes = List<String>.from(
          newMagasinData['employes'] ?? [],
        );

        if (!employes.contains(_userId)) {
          employes.add(_userId);
          await _firestore.collection('magasins').doc(magasinId).update({
            'employes': employes,
            'nombreEmployes': employes.length,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      // Mettre à jour les variables locales
      setState(() {
        _currentMagasinId = magasinId;
        _currentMagasinName = magasinName;
        _hasNoMagasins = false;
      });

      // Appeler le callback si présent
      if (widget.onMagasinChanged != null) {
        widget.onMagasinChanged!();
      }

      // S'assurer que le widget est toujours monté avant d'afficher le SnackBar
      if (!mounted) return;

      // Masquer tout SnackBar existant avant d'en afficher un nouveau
      ScaffoldMessenger.of(context).clearSnackBars();

      // Afficher une confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Connecté au magasin: $magasinName',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: AppColors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: AppColors.vert, width: 1),
          ),
          duration: const Duration(seconds: 2),
          action: SnackBarAction(
            label: 'OK',
            textColor: AppColors.vert,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
          ),
        ),
      );
    } catch (e) {
      print('Erreur lors du changement de magasin: $e');

      // Vérifier que le widget est toujours monté
      if (!mounted) return;

      // Masquer tout SnackBar existant
      ScaffoldMessenger.of(context).clearSnackBars();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Erreur lors du changement de magasin: $e',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(color: AppColors.orange, width: 1),
          ),
          duration: const Duration(seconds: 3),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Afficher un dialogue avec la liste des magasins de vente
  void _showMagasinSelector() {
    // Si aucun magasin de vente n'est disponible, afficher un message d'information
    if (_hasNoMagasins || _magasins.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          titleTextStyle: TextStyle(
            color: AppColors.orange,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
          title: const Text('Aucun magasin de vente'),
          content: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.orange.withOpacity(0.3)),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.store_mall_directory_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun magasin de vente actif n\'est disponible pour le moment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[600], fontSize: 16),
                ),
                const SizedBox(height: 8),
                Text(
                  'Types autorisés : Magasin Principal, Magasin Central, Sous magasin',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Veuillez contacter l\'administrateur pour créer ou activer un magasin de vente.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey[500], fontSize: 14),
                ),
              ],
            ),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
            side: BorderSide(color: AppColors.orange, width: 1),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text('Fermer', style: TextStyle(color: AppColors.vert)),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _loadUserAndMagasins(); // Recharger les données
              },
              child: Text(
                'Actualiser',
                style: TextStyle(color: AppColors.orange),
              ),
            ),
          ],
        ),
      );
      return;
    }

    // Afficher la liste normale des magasins de vente
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        titleTextStyle: TextStyle(
          color: AppColors.orange,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
        title: const Text('Changer de magasin de vente'),
        content: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.orange.withOpacity(0.3)),
          ),
          width: 700,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _magasins.length,
            itemBuilder: (context, index) {
              final magasin = _magasins[index];
              final bool isSelected = magasin['id'] == _currentMagasinId;

              return ListTile(
                title: Text(
                  magasin['nom'],
                  style: TextStyle(
                    color: isSelected ? AppColors.vert : Colors.black87,
                    fontWeight: isSelected
                        ? FontWeight.bold
                        : FontWeight.normal,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      magasin['ville'],
                      style: TextStyle(color: Colors.grey[600]),
                    ),
                    Text(
                      magasin['type'],
                      style: TextStyle(
                        color: AppColors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                selected: isSelected,
                selectedTileColor: AppColors.vert.withOpacity(0.1),
                leading: isSelected
                    ? Icon(Icons.check_circle, color: AppColors.vert)
                    : Icon(Icons.store, color: AppColors.orange),
                onTap: () {
                  Navigator.of(context).pop();
                  _changeMagasin(magasin['id'], magasin['nom']);
                },
              );
            },
          ),
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(15),
          side: BorderSide(color: AppColors.orange, width: 1),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Annuler', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Ne rien afficher si l'utilisateur n'a pas les permissions nécessaires
    if (!(_userPermissions['isAdmin'] ?? false) &&
        !(_userPermissions['isInterneSuper'] ?? false) &&
        !(_userPermissions['isControleur'] ?? false)) {
      return const SizedBox.shrink();
    }

    return _isLoading
        ? SizedBox(
            height: 40,
            width: 40,
            child: CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
              strokeWidth: 2,
            ),
          )
        : InkWell(
            onTap: _showMagasinSelector,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _hasNoMagasins ? Colors.grey : AppColors.orange,
                ),
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: _hasNoMagasins
                      ? [
                          Colors.grey.withOpacity(0.1),
                          Colors.grey.withOpacity(0.05),
                        ]
                      : [
                          AppColors.orange.withOpacity(0.1),
                          AppColors.vert.withOpacity(0.1),
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _hasNoMagasins
                        ? Icons.store_mall_directory_outlined
                        : Icons.store,
                    color: _hasNoMagasins ? Colors.grey : AppColors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currentMagasinName,
                    style: TextStyle(
                      color: _hasNoMagasins ? Colors.grey : AppColors.vert,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    color: _hasNoMagasins ? Colors.grey : AppColors.orange,
                  ),
                ],
              ),
            ),
          );
  }
}
