import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/variable/couleur.dart';

class EntrepotStockageSwitcher extends StatefulWidget {
  final Function? onEntrepotChanged;

  const EntrepotStockageSwitcher({
    Key? key,
    this.onEntrepotChanged,
  }) : super(key: key);

  @override
  State<EntrepotStockageSwitcher> createState() => _EntrepotStockageSwitcherState();
}

class _EntrepotStockageSwitcherState extends State<EntrepotStockageSwitcher> {
  final ProfilService _profilService = ProfilService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Type d'entrepôt de stockage autorisé
  static const String _typeEntrepotStockage = 'Entrepôt de Stockage';

  bool _isLoading = true;
  String _currentEntrepotId = '';
  String _currentEntrepotName = 'Aucun entrepôt';
  List<Map<String, dynamic>> _entrepots = [];
  Map<String, bool> _userPermissions = {};
  String _userId = '';
  bool _hasNoEntrepots = false;

  @override
  void initState() {
    super.initState();
    _loadUserAndEntrepots();
  }

  // Charger le profil de l'utilisateur et les entrepôts de stockage uniquement
  Future<void> _loadUserAndEntrepots() async {
    setState(() {
      _isLoading = true;
      _hasNoEntrepots = false;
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

        // Récupérer l'entrepôt actuel de l'utilisateur
        final userData = profileData['raw'];
        _currentEntrepotId = userData['magasinId'] ?? '';

        // Charger UNIQUEMENT les entrepôts de stockage actifs
        QuerySnapshot entrepotsSnapshot = await _firestore
            .collection('magasins')
            .where('actif', isEqualTo: true)
            .where('typeMagasin', isEqualTo: _typeEntrepotStockage)
            .orderBy('dateCreation', descending: true)
            .get();

        _entrepots = [];
        bool currentEntrepotFound = false;

        // Vérifier s'il y a des entrepôts de stockage disponibles
        if (entrepotsSnapshot.docs.isEmpty) {
          setState(() {
            _hasNoEntrepots = true;
            _currentEntrepotName = 'Aucun entrepôt';
            _currentEntrepotId = '';
          });
        } else {
          for (var doc in entrepotsSnapshot.docs) {
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
            
            // Double vérification du type
            String typeEtablissement = data['typeMagasin'] ?? '';
            if (typeEtablissement != _typeEntrepotStockage) {
              continue; // Passer au suivant si ce n'est pas un entrepôt de stockage
            }

            _entrepots.add({
              'id': doc.id,
              'nom': data['nom'] ?? 'Entrepôt sans nom',
              'ville': data['ville'] ?? 'Sans localité',
              'type': typeEtablissement,
              'capacite': data['capaciteStockage'] ?? 'Non définie',
            });

            // Si c'est l'entrepôt actuel, mettre à jour le nom
            if (doc.id == _currentEntrepotId) {
              _currentEntrepotName = data['nom'] ?? 'Entrepôt sans nom';
              currentEntrepotFound = true;
            }
          }

          // Si l'entrepôt actuel n'existe plus dans les entrepôts de stockage actifs
          // ou n'est pas un entrepôt de stockage
          if (!currentEntrepotFound && _currentEntrepotId.isNotEmpty) {
            // Vérifier si l'établissement actuel existe mais n'est pas un entrepôt de stockage
            DocumentSnapshot currentEtablissementDoc = await _firestore
                .collection('magasins')
                .doc(_currentEntrepotId)
                .get();
                
            if (currentEtablissementDoc.exists) {
              Map<String, dynamic> currentEtablissementData = 
                  currentEtablissementDoc.data() as Map<String, dynamic>;
              String currentEtablissementType = currentEtablissementData['typeMagasin'] ?? '';
              
              if (currentEtablissementType == _typeEntrepotStockage) {
                _currentEntrepotName = 'Entrepôt inactif';
              } else {
                _currentEntrepotName = 'Établissement non autorisé (${currentEtablissementType})';
              }
            } else {
              _currentEntrepotName = 'Établissement supprimé';
            }
          }
        }
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      setState(() {
        _hasNoEntrepots = true;
        _currentEntrepotName = 'Erreur de chargement';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Méthode pour changer d'entrepôt de stockage
  Future<void> _changeEntrepot(String entrepotId, String entrepotName) async {
    if (_currentEntrepotId == entrepotId) {
      return; // Ne rien faire si c'est déjà l'entrepôt actuel
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Vérifier que l'entrepôt sélectionné est bien un entrepôt de stockage
      DocumentSnapshot entrepotDoc = await _firestore
          .collection('magasins')
          .doc(entrepotId)
          .get();
          
      if (!entrepotDoc.exists) {
        throw Exception('L\'entrepôt sélectionné n\'existe pas');
      }
      
      Map<String, dynamic> entrepotData = entrepotDoc.data() as Map<String, dynamic>;
      String typeEtablissement = entrepotData['typeMagasin'] ?? '';
      
      if (typeEtablissement != _typeEntrepotStockage) {
        throw Exception('Etablissement');
      }

      // Mise à jour du document utilisateur
      await _firestore.collection('appsusers').doc(_userId).update({
        'magasinId': entrepotId,
        'currentMagasinId': entrepotId,
        'isAffectedToMagasin': true,
        'updatedAt': FieldValue.serverTimestamp(),
        'userId': _userId,
      });

      // Mise à jour des listes d'employés des établissements
      if (_currentEntrepotId.isNotEmpty) {
        // Supprimer l'utilisateur de l'ancien établissement
        final oldEtablissementDoc = await _firestore
            .collection('magasins')
            .doc(_currentEntrepotId)
            .get();
        if (oldEtablissementDoc.exists) {
          final oldEtablissementData = oldEtablissementDoc.data() as Map<String, dynamic>;
          List<String> employes =
              List<String>.from(oldEtablissementData['employes'] ?? []);

          if (employes.contains(_userId)) {
            employes.remove(_userId);
            await _firestore
                .collection('magasins')
                .doc(_currentEntrepotId)
                .update({
              'employes': employes,
              'nombreEmployes': employes.length,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }

      // Ajouter l'utilisateur au nouvel entrepôt
      final newEntrepotDoc =
          await _firestore.collection('magasins').doc(entrepotId).get();
      if (newEntrepotDoc.exists) {
        final newEntrepotData = newEntrepotDoc.data() as Map<String, dynamic>;
        List<String> employes =
            List<String>.from(newEntrepotData['employes'] ?? []);

        if (!employes.contains(_userId)) {
          employes.add(_userId);
          await _firestore.collection('magasins').doc(entrepotId).update({
            'employes': employes,
            'nombreEmployes': employes.length,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      // Mettre à jour les variables locales
      setState(() {
        _currentEntrepotId = entrepotId;
        _currentEntrepotName = entrepotName;
        _hasNoEntrepots = false;
      });

      // Appeler le callback si présent
      if (widget.onEntrepotChanged != null) {
        widget.onEntrepotChanged!();
      }

      // Afficher une confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Connecté à l\'entrepôt: $entrepotName',
                style: TextStyle(color: Colors.white),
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
      print('Erreur lors du changement d\'entrepôt: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Erreur lors du changement d\'entrepôt: $e',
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
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Afficher un dialogue avec la liste des entrepôts de stockage
  void _showEntrepotSelector() {
    // Si aucun entrepôt de stockage n'est disponible, afficher un message d'information
    if (_hasNoEntrepots || _entrepots.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          titleTextStyle: TextStyle(
            color: AppColors.orange,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
          title: const Text('Aucun entrepôt de stockage'),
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
                  Icons.warehouse_outlined,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun entrepôt de stockage actif n\'est disponible pour le moment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Type autorisé : Entrepôt de Stockage',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Veuillez contacter l\'administrateur pour créer ou activer un entrepôt de stockage.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 14,
                  ),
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
              child: Text(
                'Fermer',
                style: TextStyle(color: AppColors.vert),
              ),
            ),
            TextButton(
              onPressed: () {
                Navigator.of(context).pop();
                _loadUserAndEntrepots(); // Recharger les données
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

    // Afficher la liste normale des entrepôts de stockage
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        titleTextStyle: TextStyle(
          color: AppColors.orange,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
        title: const Text('Changer d\'entrepôt de stockage'),
        content: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.orange.withOpacity(0.3)),
          ),
          width: 700,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _entrepots.length,
            itemBuilder: (context, index) {
              final entrepot = _entrepots[index];
              final bool isSelected = entrepot['id'] == _currentEntrepotId;

              return ListTile(
                title: Text(
                  entrepot['nom'],
                  style: TextStyle(
                    color: isSelected ? AppColors.vert : Colors.black87,
                    fontWeight:
                        isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entrepot['ville'],
                      style: TextStyle(
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      'Capacité: ${entrepot['capacite']}',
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
                    : Icon(Icons.warehouse, color: AppColors.orange),
                trailing: Icon(
                  Icons.inventory_2,
                  color: Colors.grey[400],
                  size: 20,
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _changeEntrepot(entrepot['id'], entrepot['nom']);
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
            child: Text(
              'Annuler',
              style: TextStyle(color: Colors.red),
            ),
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
            onTap: _showEntrepotSelector,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _hasNoEntrepots ? Colors.grey : AppColors.orange,
                ),
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: _hasNoEntrepots
                      ? [
                          Colors.grey.withOpacity(0.1),
                          Colors.grey.withOpacity(0.05)
                        ]
                      : [
                          AppColors.orange.withOpacity(0.1),
                          AppColors.vert.withOpacity(0.1)
                        ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    _hasNoEntrepots
                        ? Icons.warehouse_outlined
                        : Icons.warehouse,
                    color: _hasNoEntrepots ? Colors.grey : AppColors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _currentEntrepotName,
                    style: TextStyle(
                      color: _hasNoEntrepots ? Colors.grey : AppColors.vert,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    color: _hasNoEntrepots ? Colors.grey : AppColors.orange,
                  ),
                ],
              ),
            ),
          );
  }
}