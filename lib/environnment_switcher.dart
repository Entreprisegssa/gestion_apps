import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/variable/couleur.dart';

class EnvironmentSwitcher extends StatefulWidget {
  final VoidCallback? onEnvironmentChanged;
  
  const EnvironmentSwitcher({
    Key? key,
    this.onEnvironmentChanged,
  }) : super(key: key);

  @override
  State<EnvironmentSwitcher> createState() => _EnvironmentSwitcherState();
}

class _EnvironmentSwitcherState extends State<EnvironmentSwitcher> {
  final ProfilService _profilService = ProfilService();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  String _selectedEnvironment = 'commodities1'; // Valeur par défaut
  bool _isExpanded = false;

  // Définition des environnements avec leurs types de magasins correspondants
  final List<EnvironmentItem> _environments = [
    EnvironmentItem(
      id: 'commodities1',
      name: 'apps Gestion',
      subtitle: 'Magasins de vente',
      icon: Icons.store,
      color: AppColors.vert,
      reportRoute: '/rapport_par_produit',
      description: 'Gestion des magasins de vente',
      allowedMagasinTypes: ['Magasin Principal', 'Magasin Central', 'Sous magasin'],
      defaultMagasinType: 'Magasin Principal',
    ),
    EnvironmentItem(
      id: 'yedie',
      name: 'Yedie',
      subtitle: 'Entrepôts de stockage',
      icon: Icons.warehouse,
      color: AppColors.orange,
      reportRoute: '/rapport_yedie',
      description: 'Gestion des entrepôts de stockage',
      allowedMagasinTypes: ['Entrepôt de Stockage'],
      defaultMagasinType: 'Entrepôt de Stockage',
    ),
    EnvironmentItem(
      id: 'commodities2',
      name: 'Commodities 2',
      subtitle: 'Entrepôts d\'export',
      icon: Icons.flight_takeoff,
      color: AppColors.vert,
      reportRoute: '/rapport_commodities2',
      description: 'Gestion des entrepôts d\'export',
      allowedMagasinTypes: ['Entrepôt d\'Export'],
      defaultMagasinType: 'Entrepôt d\'Export',
    ),
  ];

  @override
  void initState() {
    super.initState();
    _detectCurrentEnvironment();
  }

  // Détecter l'environnement actuel basé sur l'URL
  void _detectCurrentEnvironment() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        final currentLocation = GoRouter.of(context).routeInformationProvider?.value?.location ?? '';
        print('Current location: $currentLocation');
        
        String detectedEnvironment = 'commodities1'; // Par défaut
        
        if (currentLocation.contains('yedie')) {
          detectedEnvironment = 'yedie';
        } else if (currentLocation.contains('commodities2')) {
          detectedEnvironment = 'commodities2';
        }
        
        print('Detected environment: $detectedEnvironment');
        
        if (mounted && detectedEnvironment != _selectedEnvironment) {
          setState(() {
            _selectedEnvironment = detectedEnvironment;
          });
        }
      }
    });
  }

  // Affectation en arrière-plan (async sans await)
  void _assignDefaultMagasinInBackground(EnvironmentItem environment) {
    // Lancer l'affectation en arrière-plan sans bloquer l'UI
    _performBackgroundAssignment(environment).then((result) {
      if (mounted) {
        if (result['success']) {
          // Afficher un message de succès discret
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      result['message'],
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
              backgroundColor: environment.color,
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              duration: const Duration(seconds: 2),
              margin: EdgeInsets.only(
                bottom: MediaQuery.of(context).size.height - 150,
                left: 20,
                right: 20,
              ),
            ),
          );
        } else if (result['showError']) {
          // Afficher uniquement les erreurs importantes
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.warning, color: Colors.white, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      result['message'],
                      style: TextStyle(color: Colors.white, fontSize: 13),
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.orange[600],
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
              duration: const Duration(seconds: 3),
            ),
          );
        }
      }
    }).catchError((error) {
      print('Erreur lors de l\'affectation en arrière-plan: $error');
    });
  }

  // Méthode d'affectation en arrière-plan
  Future<Map<String, dynamic>> _performBackgroundAssignment(EnvironmentItem environment) async {
    try {
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        return {
          'success': false, 
          'showError': false, 
          'message': 'Utilisateur non connecté'
        };
      }

      String userId = currentUser.uid;

      // Vérifier l'affectation actuelle
      final result = await _profilService.getCurrentUserProfile();
      String? currentMagasinId;
      
      if (result['success']) {
        final userData = result['data']['raw'];
        currentMagasinId = userData['magasinId'];
      }

      // Vérifier si l'utilisateur est déjà affecté au bon type d'établissement
      if (currentMagasinId != null && currentMagasinId.isNotEmpty) {
        DocumentSnapshot currentMagasinDoc = await _firestore
            .collection('magasins')
            .doc(currentMagasinId)
            .get();
            
        if (currentMagasinDoc.exists) {
          Map<String, dynamic> currentMagasinData = 
              currentMagasinDoc.data() as Map<String, dynamic>;
          String currentMagasinType = currentMagasinData['typeMagasin'] ?? '';
          bool isActive = currentMagasinData['actif'] ?? false;
          
          // Si déjà connecté au bon type et actif, ne rien faire
          if (isActive && environment.allowedMagasinTypes.contains(currentMagasinType)) {
            return {
              'success': true,
              'showError': false,
              'message': 'Connecté à: ${currentMagasinData['nom'] ?? 'Établissement actuel'}'
            };
          }
        }
      }

      // Rechercher un magasin approprié
      QuerySnapshot magasinsSnapshot;
      
      if (environment.allowedMagasinTypes.length == 1) {
        // Pour Yedie et Commodities 2 (un seul type)
        magasinsSnapshot = await _firestore
            .collection('magasins')
            .where('actif', isEqualTo: true)
            .where('typeMagasin', isEqualTo: environment.defaultMagasinType)
            .orderBy('dateCreation', descending: false)
            .limit(1)
            .get();
      } else {
        // Pour apps Gestion (plusieurs types possibles)
        // Priorité au type par défaut
        magasinsSnapshot = await _firestore
            .collection('magasins')
            .where('actif', isEqualTo: true)
            .where('typeMagasin', isEqualTo: environment.defaultMagasinType)
            .orderBy('dateCreation', descending: false)
            .limit(1)
            .get();
            
        // Si pas de magasin principal, chercher dans les autres types
        if (magasinsSnapshot.docs.isEmpty) {
          magasinsSnapshot = await _firestore
              .collection('magasins')
              .where('actif', isEqualTo: true)
              .where('typeMagasin', whereIn: environment.allowedMagasinTypes)
              .orderBy('dateCreation', descending: false)
              .limit(1)
              .get();
        }
      }

      if (magasinsSnapshot.docs.isEmpty) {
        return {
          'success': false,
          'showError': true,
          'message': 'Aucun ${_getEnvironmentTypeDescription(environment)} actif disponible'
        };
      }

      // Affecter au nouveau magasin
      DocumentSnapshot magasinDoc = magasinsSnapshot.docs.first;
      String newMagasinId = magasinDoc.id;
      Map<String, dynamic> magasinData = magasinDoc.data() as Map<String, dynamic>;
      String magasinName = magasinData['nom'] ?? 'Établissement par défaut';

      // Mettre à jour l'utilisateur
      await _firestore.collection('appsusers').doc(userId).update({
        'magasinId': newMagasinId,
        'currentMagasinId': newMagasinId,
        'isAffectedToMagasin': true,
        'updatedAt': FieldValue.serverTimestamp(),
        'userId': userId,
      });

      // Gérer les listes d'employés en arrière-plan
      _updateEmployeeLists(userId, currentMagasinId, newMagasinId);

      return {
        'success': true,
        'showError': false,
        'message': 'Affecté à: $magasinName'
      };

    } catch (e) {
      print('Erreur lors de l\'affectation: $e');
      return {
        'success': false,
        'showError': true,
        'message': 'Erreur d\'affectation: ${e.toString().substring(0, 50)}...'
      };
    }
  }

  // Mise à jour des listes d'employés en arrière-plan
  void _updateEmployeeLists(String userId, String? oldMagasinId, String newMagasinId) {
    // Exécuter de manière asynchrone sans bloquer
    Future.microtask(() async {
      try {
        // Supprimer de l'ancien magasin
        if (oldMagasinId != null && oldMagasinId.isNotEmpty && oldMagasinId != newMagasinId) {
          final oldMagasinDoc = await _firestore
              .collection('magasins')
              .doc(oldMagasinId)
              .get();
          
          if (oldMagasinDoc.exists) {
            final oldMagasinData = oldMagasinDoc.data() as Map<String, dynamic>;
            List<String> employes = List<String>.from(oldMagasinData['employes'] ?? []);
            
            if (employes.contains(userId)) {
              employes.remove(userId);
              await _firestore.collection('magasins').doc(oldMagasinId).update({
                'employes': employes,
                'nombreEmployes': employes.length,
                'updatedAt': FieldValue.serverTimestamp(),
              });
            }
          }
        }

        // Ajouter au nouveau magasin
        final newMagasinDoc = await _firestore.collection('magasins').doc(newMagasinId).get();
        if (newMagasinDoc.exists) {
          final newMagasinData = newMagasinDoc.data() as Map<String, dynamic>;
          List<String> employes = List<String>.from(newMagasinData['employes'] ?? []);
          
          if (!employes.contains(userId)) {
            employes.add(userId);
            await _firestore.collection('magasins').doc(newMagasinId).update({
              'employes': employes,
              'nombreEmployes': employes.length,
              'updatedAt': FieldValue.serverTimestamp(),
            });
          }
        }
      } catch (e) {
        print('Erreur lors de la mise à jour des listes d\'employés: $e');
      }
    });
  }

  // Obtenir la description du type d'environnement
  String _getEnvironmentTypeDescription(EnvironmentItem environment) {
    switch (environment.id) {
      case 'commodities1':
        return 'magasin de vente';
      case 'yedie':
        return 'entrepôt de stockage';
      case 'commodities2':
        return 'entrepôt d\'export';
      default:
        return 'établissement';
    }
  }

  // Changer d'environnement avec redirection immédiate
  void _switchEnvironment(String environmentId) {
    final environment = _environments.firstWhere((env) => env.id == environmentId);
    
    // 1. Mettre à jour l'état immédiatement
    setState(() {
      _selectedEnvironment = environmentId;
      _isExpanded = false;
    });

    // 2. Rediriger immédiatement
    context.go(environment.reportRoute);
    
    // 3. Appeler le callback immédiatement
    widget.onEnvironmentChanged?.call();

    // 4. Afficher un message de redirection immédiat
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(environment.icon, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Text(
              'Basculement vers ${environment.name}...',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        backgroundColor: environment.color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        duration: const Duration(milliseconds: 1500),
      ),
    );

    // 5. Lancer l'affectation en arrière-plan
    _assignDefaultMagasinInBackground(environment);
  }

  @override
  Widget build(BuildContext context) {
    final currentEnvironment = _environments.firstWhere(
      (env) => env.id == _selectedEnvironment,
      orElse: () => _environments.first,
    );

    return Container(
      constraints: const BoxConstraints(minWidth: 200, maxWidth: 280),
      child: Card(
        elevation: 2,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        child: Theme(
          data: Theme.of(context).copyWith(
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            dividerColor: Colors.transparent,
          ),
          child: ExpansionTile(
            key: ValueKey(_selectedEnvironment),
            initiallyExpanded: false,
            maintainState: false,
            tilePadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            childrenPadding: const EdgeInsets.only(left: 8, right: 8, bottom: 12),
            backgroundColor: Colors.transparent,
            collapsedBackgroundColor: Colors.transparent,
            iconColor: currentEnvironment.color,
            collapsedIconColor: currentEnvironment.color,
            textColor: currentEnvironment.color,
            collapsedTextColor: currentEnvironment.color,
            onExpansionChanged: (expanded) {
              setState(() {
                _isExpanded = expanded;
              });
            },
            leading: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: currentEnvironment.color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                currentEnvironment.icon,
                color: currentEnvironment.color,
                size: 20,
              ),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  currentEnvironment.name,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: currentEnvironment.color,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  currentEnvironment.subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
            children: [
              Container(
                decoration: BoxDecoration(
                  color: Colors.grey[50],
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  children: _environments.map((environment) {
                    final isSelected = environment.id == _selectedEnvironment;
                    
                    return Container(
                      margin: const EdgeInsets.symmetric(vertical: 1),
                      decoration: BoxDecoration(
                        color: isSelected 
                            ? environment.color.withOpacity(0.1)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(6),
                        border: isSelected 
                            ? Border.all(color: environment.color.withOpacity(0.3), width: 1)
                            : null,
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(6),
                          onTap: () {
                            if (!isSelected) {
                              _switchEnvironment(environment.id);
                            }
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: isSelected 
                                        ? environment.color 
                                        : environment.color.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Icon(
                                    environment.icon,
                                    color: isSelected ? Colors.white : environment.color,
                                    size: 16,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        environment.name,
                                        style: TextStyle(
                                          fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                                          fontSize: 13,
                                          color: isSelected ? environment.color : Colors.grey[800],
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        environment.description,
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey[600],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isSelected)
                                  Icon(
                                    Icons.check_circle,
                                    color: environment.color,
                                    size: 18,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Classe pour définir un environnement
class EnvironmentItem {
  final String id;
  final String name;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String reportRoute;
  final String description;
  final List<String> allowedMagasinTypes;
  final String defaultMagasinType;

  const EnvironmentItem({
    required this.id,
    required this.name,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.reportRoute,
    required this.description,
    required this.allowedMagasinTypes,
    required this.defaultMagasinType,
  });
}

// Widget compact pour l'AppBar - Version rapide
class CompactEnvironmentSwitcher extends StatefulWidget {
  final VoidCallback? onEnvironmentChanged;
  
  const CompactEnvironmentSwitcher({
    Key? key,
    this.onEnvironmentChanged,
  }) : super(key: key);

  @override
  State<CompactEnvironmentSwitcher> createState() => _CompactEnvironmentSwitcherState();
}

class _CompactEnvironmentSwitcherState extends State<CompactEnvironmentSwitcher> {
  String? _selectedEnvironment = 'commodities1';

  final List<EnvironmentItem> _environments = [
    EnvironmentItem(
      id: 'commodities1',
      name: 'apps',
      subtitle: 'Vente',
      icon: Icons.store,
      color: AppColors.vert,
      reportRoute: '/rapport_par_produit',
      description: 'Magasins',
      allowedMagasinTypes: ['Magasin Principal', 'Magasin Central', 'Sous magasin'],
      defaultMagasinType: 'Magasin Principal',
    ),
    EnvironmentItem(
      id: 'yedie',
      name: 'Yedie',
      subtitle: 'Stockage',
      icon: Icons.warehouse,
      color: AppColors.orange,
      reportRoute: '/rapport_yedie',
      description: 'Entrepôts',
      allowedMagasinTypes: ['Entrepôt de Stockage'],
      defaultMagasinType: 'Entrepôt de Stockage',
    ),
    EnvironmentItem(
      id: 'commodities2',
      name: 'Com2',
      subtitle: 'Export',
      icon: Icons.flight_takeoff,
      color: AppColors.vert,
      reportRoute: '/rapport_commodities2',
      description: 'Export',
      allowedMagasinTypes: ['Entrepôt d\'Export'],
      defaultMagasinType: 'Entrepôt d\'Export',
    ),
  ];

  void _switchEnvironment(String environmentId) {
    final environment = _environments.firstWhere((env) => env.id == environmentId);
    
    setState(() {
      _selectedEnvironment = environmentId;
    });

    // Redirection immédiate
    context.go(environment.reportRoute);
    widget.onEnvironmentChanged?.call();
  }

  @override
  Widget build(BuildContext context) {
    final currentEnvironment = _environments.firstWhere(
      (env) => env.id == _selectedEnvironment,
      orElse: () => _environments.first,
    );

    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.grey.shade300, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedEnvironment,
          icon: Icon(Icons.keyboard_arrow_down, 
                   color: currentEnvironment.color, size: 16),
          style: TextStyle(color: currentEnvironment.color),
          dropdownColor: Colors.white,
          borderRadius: BorderRadius.circular(12),
          items: _environments.map((environment) {
            return DropdownMenuItem<String>(
              value: environment.id,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    environment.icon,
                    color: environment.color,
                    size: 16,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    environment.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                      color: environment.color,
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
          onChanged: (String? newValue) {
            if (newValue != null && newValue != _selectedEnvironment) {
              _switchEnvironment(newValue);
            }
          },
          selectedItemBuilder: (BuildContext context) {
            return _environments.map((environment) {
              return Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    environment.icon,
                    color: environment.color,
                    size: 16,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    environment.name,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: environment.color,
                    ),
                  ),
                ],
              );
            }).toList();
          },
        ),
      ),
    );
  }
}