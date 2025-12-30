import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/variable/couleur.dart';

class EntrepotExportSwitcher extends StatefulWidget {
  final Function? onEntrepotExportChanged;

  const EntrepotExportSwitcher({
    Key? key,
    this.onEntrepotExportChanged,
  }) : super(key: key);

  @override
  State<EntrepotExportSwitcher> createState() => _EntrepotExportSwitcherState();
}

class _EntrepotExportSwitcherState extends State<EntrepotExportSwitcher> {
  final ProfilService _profilService = ProfilService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Type d'entrepôt d'export autorisé
  static const String _typeEntrepotExport = 'Entrepôt d\'Export';

  bool _isLoading = true;
  String _currentEntrepotExportId = '';
  String _currentEntrepotExportName = 'Aucun entrepôt d\'export';
  List<Map<String, dynamic>> _entrepotsExport = [];
  Map<String, bool> _userPermissions = {};
  String _userId = '';
  bool _hasNoEntrepotsExport = false;

  @override
  void initState() {
    super.initState();
    _loadUserAndEntrepotsExport();
  }

  // Charger le profil de l'utilisateur et les entrepôts d'export uniquement
  Future<void> _loadUserAndEntrepotsExport() async {
    setState(() {
      _isLoading = true;
      _hasNoEntrepotsExport = false;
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

        // Récupérer l'entrepôt d'export actuel de l'utilisateur
        final userData = profileData['raw'];
        _currentEntrepotExportId = userData['magasinId'] ?? '';

        // Charger UNIQUEMENT les entrepôts d'export actifs
        QuerySnapshot entrepotsExportSnapshot = await _firestore
            .collection('magasins')
            .where('actif', isEqualTo: true)
            .where('typeMagasin', isEqualTo: _typeEntrepotExport)
            .orderBy('dateCreation', descending: true)
            .get();

        _entrepotsExport = [];
        bool currentEntrepotExportFound = false;

        // Vérifier s'il y a des entrepôts d'export disponibles
        if (entrepotsExportSnapshot.docs.isEmpty) {
          setState(() {
            _hasNoEntrepotsExport = true;
            _currentEntrepotExportName = 'Aucun entrepôt';
            _currentEntrepotExportId = '';
          });
        } else {
          for (var doc in entrepotsExportSnapshot.docs) {
            Map<String, dynamic> data = doc.data() as Map<String, dynamic>;

            // Double vérification du type
            String typeEtablissement = data['typeMagasin'] ?? '';
            if (typeEtablissement != _typeEntrepotExport) {
              continue; // Passer au suivant si ce n'est pas un entrepôt d'export
            }

            _entrepotsExport.add({
              'id': doc.id,
              'nom': data['nom'] ?? 'Entrepôt d\'export sans nom',
              'ville': data['ville'] ?? 'Sans localité',
              'type': typeEtablissement,
              'capaciteExport': data['capaciteExport'] ?? 'Non définie',
              'zonesExport': data['zonesExport'] ?? [],
              'certificationsExport': data['certificationsExport'] ?? [],
            });

            // Si c'est l'entrepôt d'export actuel, mettre à jour le nom
            if (doc.id == _currentEntrepotExportId) {
              _currentEntrepotExportName =
                  data['nom'] ?? 'Entrepôt d\'export sans nom';
              currentEntrepotExportFound = true;
            }
          }

          // Si l'entrepôt d'export actuel n'existe plus dans les entrepôts d'export actifs
          // ou n'est pas un entrepôt d'export
          if (!currentEntrepotExportFound &&
              _currentEntrepotExportId.isNotEmpty) {
            // Vérifier si l'établissement actuel existe mais n'est pas un entrepôt d'export
            DocumentSnapshot currentEtablissementDoc = await _firestore
                .collection('magasins')
                .doc(_currentEntrepotExportId)
                .get();

            if (currentEtablissementDoc.exists) {
              Map<String, dynamic> currentEtablissementData =
                  currentEtablissementDoc.data() as Map<String, dynamic>;
              String currentEtablissementType =
                  currentEtablissementData['typeMagasin'] ?? '';

              if (currentEtablissementType == _typeEntrepotExport) {
                _currentEntrepotExportName = 'Entrepôt d\'export inactif';
              } else {
                _currentEntrepotExportName =
                    'Établissement non autorisé (${currentEtablissementType})';
              }
            } else {
              _currentEntrepotExportName = 'Établissement supprimé';
            }
          }
        }
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      setState(() {
        _hasNoEntrepotsExport = true;
        _currentEntrepotExportName = 'Erreur de chargement';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Méthode pour changer d'entrepôt d'export
  Future<void> _changeEntrepotExport(
      String entrepotExportId, String entrepotExportName) async {
    if (_currentEntrepotExportId == entrepotExportId) {
      return; // Ne rien faire si c'est déjà l'entrepôt d'export actuel
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Vérifier que l'entrepôt sélectionné est bien un entrepôt d'export
      DocumentSnapshot entrepotExportDoc =
          await _firestore.collection('magasins').doc(entrepotExportId).get();

      if (!entrepotExportDoc.exists) {
        throw Exception('L\'entrepôt d\'export sélectionné n\'existe pas');
      }

      Map<String, dynamic> entrepotExportData =
          entrepotExportDoc.data() as Map<String, dynamic>;
      String typeEtablissement = entrepotExportData['typeMagasin'] ?? '';

      if (typeEtablissement != _typeEntrepotExport) {
        throw Exception('Etablissement ');
      }

      // Mise à jour du document utilisateur
      await _firestore.collection('appsusers').doc(_userId).update({
        'magasinId': entrepotExportId,
        'currentMagasinId': entrepotExportId,
        'isAffectedToMagasin': true,
        'updatedAt': FieldValue.serverTimestamp(),
        'userId': _userId,
      });

      // Mise à jour des listes d'employés des établissements
      if (_currentEntrepotExportId.isNotEmpty) {
        // Supprimer l'utilisateur de l'ancien établissement
        final oldEtablissementDoc = await _firestore
            .collection('magasins')
            .doc(_currentEntrepotExportId)
            .get();
        if (oldEtablissementDoc.exists) {
          final oldEtablissementData =
              oldEtablissementDoc.data() as Map<String, dynamic>;
          List<String> employes =
              List<String>.from(oldEtablissementData['employes'] ?? []);

          if (employes.contains(_userId)) {
            employes.remove(_userId);
            await _firestore
                .collection('magasins')
                .doc(_currentEntrepotExportId)
                .update({
              'employes': employes,
              'nombreEmployes': employes.length,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      }

      // Ajouter l'utilisateur au nouvel entrepôt d'export
      final newEntrepotExportDoc =
          await _firestore.collection('magasins').doc(entrepotExportId).get();
      if (newEntrepotExportDoc.exists) {
        final newEntrepotExportData =
            newEntrepotExportDoc.data() as Map<String, dynamic>;
        List<String> employes =
            List<String>.from(newEntrepotExportData['employes'] ?? []);

        if (!employes.contains(_userId)) {
          employes.add(_userId);
          await _firestore.collection('magasins').doc(entrepotExportId).update({
            'employes': employes,
            'nombreEmployes': employes.length,
            'updatedAt': FieldValue.serverTimestamp(),
          });
        }
      }

      // Mettre à jour les variables locales
      setState(() {
        _currentEntrepotExportId = entrepotExportId;
        _currentEntrepotExportName = entrepotExportName;
        _hasNoEntrepotsExport = false;
      });

      // Appeler le callback si présent
      if (widget.onEntrepotExportChanged != null) {
        widget.onEntrepotExportChanged!();
      }

      // Afficher une confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text(
                'Connecté à l\'entrepôt d\'export: $entrepotExportName',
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
      print('Erreur lors du changement d\'entrepôt d\'export: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Erreur lors du changement d\'entrepôt d\'export: $e',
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

  // Afficher un dialogue avec la liste des entrepôts d'export
  void _showEntrepotExportSelector() {
    // Si aucun entrepôt d'export n'est disponible, afficher un message d'information
    if (_hasNoEntrepotsExport || _entrepotsExport.isEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          titleTextStyle: TextStyle(
            color: AppColors.orange,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
          title: const Text('Aucun entrepôt d\'export'),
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
                  Icons.flight_takeoff,
                  size: 64,
                  color: Colors.grey[400],
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun entrepôt d\'export actif n\'est disponible pour le moment.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Type autorisé : Entrepôt d\'Export',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey[500],
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Veuillez contacter l\'administrateur pour créer ou activer un entrepôt d\'export.',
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
                _loadUserAndEntrepotsExport(); // Recharger les données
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

    // Afficher la liste normale des entrepôts d'export
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        titleTextStyle: TextStyle(
          color: AppColors.orange,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
        title: const Text('Changer d\'entrepôt d\'export'),
        content: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: AppColors.orange.withOpacity(0.3)),
          ),
          width: 700,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: _entrepotsExport.length,
            itemBuilder: (context, index) {
              final entrepotExport = _entrepotsExport[index];
              final bool isSelected =
                  entrepotExport['id'] == _currentEntrepotExportId;
              final List<dynamic> zonesExport =
                  entrepotExport['zonesExport'] ?? [];
              final List<dynamic> certifications =
                  entrepotExport['certificationsExport'] ?? [];

              return ListTile(
                title: Text(
                  entrepotExport['nom'],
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
                      entrepotExport['ville'],
                      style: TextStyle(
                        color: Colors.grey[600],
                      ),
                    ),
                    Text(
                      'Capacité export: ${entrepotExport['capaciteExport']}',
                      style: TextStyle(
                        color: AppColors.orange,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    if (zonesExport.isNotEmpty)
                      Text(
                        'Zones: ${zonesExport.take(2).join(', ')}${zonesExport.length > 2 ? '...' : ''}',
                        style: TextStyle(
                          color: Colors.blue[600],
                          fontSize: 11,
                        ),
                      ),
                    if (certifications.isNotEmpty)
                      Text(
                        'Certifications: ${certifications.length}',
                        style: TextStyle(
                          color: Colors.green[600],
                          fontSize: 11,
                        ),
                      ),
                  ],
                ),
                selected: isSelected,
                selectedTileColor: AppColors.vert.withOpacity(0.1),
                leading: isSelected
                    ? Icon(Icons.check_circle, color: AppColors.vert)
                    : Icon(Icons.flight_takeoff, color: AppColors.orange),
                trailing: Icon(
                  Icons.public,
                  color: Colors.grey[400],
                  size: 20,
                ),
                onTap: () {
                  Navigator.of(context).pop();
                  _changeEntrepotExport(
                      entrepotExport['id'], entrepotExport['nom']);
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
            onTap: _showEntrepotExportSelector,
            borderRadius: BorderRadius.circular(8),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                border: Border.all(
                  color: _hasNoEntrepotsExport ? Colors.grey : AppColors.orange,
                ),
                borderRadius: BorderRadius.circular(8),
                gradient: LinearGradient(
                  colors: _hasNoEntrepotsExport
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
                    _hasNoEntrepotsExport
                        ? Icons.flight_takeoff_outlined
                        : Icons.flight_takeoff,
                    color:
                        _hasNoEntrepotsExport ? Colors.grey : AppColors.orange,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _currentEntrepotExportName,
                    style: TextStyle(
                      color:
                          _hasNoEntrepotsExport ? Colors.grey : AppColors.vert,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Icon(
                    Icons.arrow_drop_down,
                    color:
                        _hasNoEntrepotsExport ? Colors.grey : AppColors.orange,
                  ),
                ],
              ),
            ),
          );
  }
}
