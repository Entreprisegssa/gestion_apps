import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/admingssa/redirection_admin_gssa.dart';

class PermissionTablet extends StatefulWidget {
  const PermissionTablet({super.key});

  @override
  State<PermissionTablet> createState() => _PermissionTabletState();
}

class _PermissionTabletState extends State<PermissionTablet> {
  // Variables pour stocker les limites
  int magasinsLimit = 0;
  int utilisateursLimit = 0;
  int produitsLimit = 0;

  // Variables pour stocker les statistiques
  int magasinsCreated = 0;
  int utilisateursCreated = 0;
  int produitsCreated = 0;

  // Constantes pour les noms de collection et document dans Firestore
  final String _collectionPath = 'PERMISSIONS';
  final String _documentId = 'limites';

  // Clés pour les champs dans Firestore
  final String _magasinsKey = 'nombre_magasin';
  final String _utilisateursKey = 'nombre_utilisateurs';
  final String _produitsKey = 'nombre_produits';

  // Référence à Firestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadLimits();
    _loadStatistics();
  }

  // Charger les limites depuis Firestore
  Future<void> _loadLimits() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Vérifie si le document existe déjà
      DocumentSnapshot doc =
          await _firestore.collection(_collectionPath).doc(_documentId).get();

      if (doc.exists) {
        // Si le document existe, récupère les valeurs
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        setState(() {
          magasinsLimit = data[_magasinsKey] ?? 0;
          utilisateursLimit = data[_utilisateursKey] ?? 0;
          produitsLimit = data[_produitsKey] ?? 0;
        });
      } else {
        // Si le document n'existe pas, le crée avec les valeurs par défaut
        await _firestore.collection(_collectionPath).doc(_documentId).set({
          _magasinsKey: magasinsLimit,
          _utilisateursKey: utilisateursLimit,
          _produitsKey: produitsLimit,
          'derniere_modification': DateTime.now(),
          'modifie_par': 'Admin'
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de chargement: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Charger les statistiques (nombre de magasins, utilisateurs et produits créés)
  Future<void> _loadStatistics() async {
    try {
      // Récupérer le nombre de magasins
      QuerySnapshot magasinsSnapshot =
          await _firestore.collection('magasins').get();
      // Récupérer le nombre d'utilisateurs
      QuerySnapshot usersSnapshot =
          await _firestore.collection('appsusers').get();
      // Récupérer le nombre de produits
      QuerySnapshot produitsSnapshot =
          await _firestore.collection('produits').get();

      setState(() {
        magasinsCreated = magasinsSnapshot.size;
        utilisateursCreated = usersSnapshot.size;
        produitsCreated = produitsSnapshot.size;
      });
    } catch (e) {
      print('Erreur lors de la récupération des statistiques: $e');
      // Utiliser des valeurs fictives en cas d'erreur
      setState(() {
        magasinsCreated = 0;
        utilisateursCreated = 0;
        produitsCreated = 0;
      });
    }
  }

  // Sauvegarder les limites dans Firestore
  Future<void> _saveLimits(String type) async {
    String lastModified =
        DateTime.now().toString().split(' ')[0]; // Format YYYY-MM-DD

    try {
      await _firestore.collection(_collectionPath).doc(_documentId).update({
        _magasinsKey: magasinsLimit,
        _utilisateursKey: utilisateursLimit,
        _produitsKey: produitsLimit,
        'derniere_modification': DateTime.now(),
        'derniere_modification_$type': DateTime.now(),
        'modifie_par': 'Admin'
      });

      // Ajouter à l'historique dans une sous-collection
      await _firestore
          .collection(_collectionPath)
          .doc(_documentId)
          .collection('historique')
          .add({
        'type': type,
        'nouvelle_valeur': _getLimitValueByType(type),
        'date': DateTime.now(),
        'utilisateur': 'Admin'
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur de sauvegarde: $e')),
      );
    }
  }

  // Récupérer la valeur limite en fonction du type
  int _getLimitValueByType(String type) {
    switch (type) {
      case 'magasins':
        return magasinsLimit;
      case 'appsusers':
        return utilisateursLimit;
      case 'produits':
        return produitsLimit;
      default:
        return 0;
    }
  }

  // Vérifier si la diminution de la limite est possible
  Future<bool> _canReduceLimit(String type, int newLimit) async {
    int currentCount = await _getCurrentCount(type);

    if (newLimit < currentCount) {
      bool proceed =
          await _showLimitWarningDialog(type, newLimit, currentCount);
      return proceed;
    }

    return true;
  }

  // Obtenir le nombre actuel d'entités
  Future<int> _getCurrentCount(String type) async {
    try {
      QuerySnapshot snapshot;

      switch (type) {
        case 'magasins':
          snapshot = await _firestore.collection('magasins').get();
          break;
        case 'appsusers':
          snapshot = await _firestore.collection('appsusers').get();
          break;
        case 'produits':
          snapshot = await _firestore.collection('produits').get();
          break;
        default:
          return 0;
      }

      return snapshot.size;
    } catch (e) {
      print('Erreur lors du comptage: $e');
      return 0;
    }
  }

  // Afficher un avertissement lorsque la limite est réduite en dessous du nombre actuel d'entités
  Future<bool> _showLimitWarningDialog(
      String type, int newLimit, int currentCount) async {
    return await showDialog<bool>(
          context: context,
          builder: (BuildContext context) {
            return AlertDialog(
              title: Text("Attention"),
              content: Text(
                  "La nouvelle limite ($newLimit) est inférieure au nombre actuel de $type ($currentCount). " +
                      "Les $type existants ne seront pas affectés, mais aucun nouveau ne pourra être créé."),
              actions: [
                TextButton(
                  child: Text("Annuler"),
                  onPressed: () {
                    Navigator.of(context).pop(false);
                  },
                ),
                TextButton(
                  child: Text("Continuer"),
                  onPressed: () {
                    Navigator.of(context).pop(true);
                  },
                ),
              ],
            );
          },
        ) ??
        false;
  }

  // Afficher le dialogue de confirmation amélioré
  void _showConfirmationDialog(String type, bool isIncrement) {
    String action = isIncrement ? "augmenter" : "diminuer";
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text("Confirmation"),
          content: Text("Voulez-vous vraiment $action la limite de $type ?"),
          actions: [
            TextButton(
              child: const Text("Annuler"),
              onPressed: () {
                Navigator.of(context).pop();
              },
            ),
            TextButton(
              child: const Text("Confirmer"),
              onPressed: () {
                if (isIncrement) {
                  _changeLimit(type, 1);
                } else {
                  _safeChangeLimit(type, -1);
                }
                Navigator.of(context).pop();
              },
            ),
          ],
        );
      },
    );
  }

  // Fonction originale de changement de limite (utilisée pour l'incrémentation)
  void _changeLimit(String type, int value) {
    setState(() {
      switch (type) {
        case 'magasins':
          magasinsLimit = (magasinsLimit + value).clamp(0, 999);
          break;
        case 'appsusers':
          utilisateursLimit = (utilisateursLimit + value).clamp(0, 999);
          break;
        case 'produits':
          produitsLimit = (produitsLimit + value).clamp(0, 999);
          break;
      }
    });
    _saveLimits(type);
    String action = value > 0 ? "augmentée" : "diminuée";
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Limite de $type $action!')),
    );
  }

  // Fonction sécurisée de changement de limite (utilisée pour la décrémentation)
  Future<void> _safeChangeLimit(String type, int value) async {
    // Si c'est une diminution, vérifier si c'est possible
    if (value < 0) {
      int newLimit;

      switch (type) {
        case 'magasins':
          newLimit = (magasinsLimit + value).clamp(0, 999);
          break;
        case 'appsusers':
          newLimit = (utilisateursLimit + value).clamp(0, 999);
          break;
        case 'produits':
          newLimit = (produitsLimit + value).clamp(0, 999);
          break;
        default:
          newLimit = 0;
      }

      bool canProceed = await _canReduceLimit(type, newLimit);
      if (!canProceed) {
        return;
      }
    }

    // Procéder à la modification
    setState(() {
      switch (type) {
        case 'magasins':
          magasinsLimit = (magasinsLimit + value).clamp(0, 999);
          break;
        case 'appsusers':
          utilisateursLimit = (utilisateursLimit + value).clamp(0, 999);
          break;
        case 'produits':
          produitsLimit = (produitsLimit + value).clamp(0, 999);
          break;
      }
    });

    await _saveLimits(type);
    String action = value > 0 ? "augmentée" : "diminuée";
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Limite de $type $action!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).push(MaterialPageRoute(
              builder: (context) => RedirectionAdminGssa(),
            ));
          },
        ),
        title: const Text("Gestion des Autorisations"),
        backgroundColor: Colors.green[700],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Gestion des Autorisations',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Définissez les limites de création pour les différentes entités de l\'application.',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.black54,
                    ),
                  ),
                  const SizedBox(height: 30),

                  // Grille de cartes de limites - adaptation pour tablette
                  Expanded(
                    child: GridView.count(
                      crossAxisCount: 2,
                      crossAxisSpacing: 20,
                      mainAxisSpacing: 20,
                      childAspectRatio: 1.5,
                      children: [
                        _buildLimitCard(
                          'magasins',
                          magasinsLimit,
                          Icons.store,
                          Colors.blue[700]!,
                          (bool isIncrement) =>
                              _showConfirmationDialog('magasins', isIncrement),
                        ),
                        _buildLimitCard(
                          'appsusers',
                          utilisateursLimit,
                          Icons.people,
                          Colors.orange[700]!,
                          (bool isIncrement) => _showConfirmationDialog(
                              'appsusers', isIncrement),
                        ),
                        _buildLimitCard(
                          'produits',
                          produitsLimit,
                          Icons.inventory,
                          Colors.green[700]!,
                          (bool isIncrement) =>
                              _showConfirmationDialog('produits', isIncrement),
                        ),
                        _buildStatisticsCard(),
                      ],
                    ),
                  ),

                  const SizedBox(height: 20),

                  // Historique des modifications
                  Expanded(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.grey.withOpacity(0.1),
                            spreadRadius: 1,
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                        border: Border.all(color: Colors.grey.withOpacity(0.1)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Historique des modifications',
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.refresh),
                                onPressed: () {
                                  // Actualiser l'historique - avec Firebase, c'est automatique
                                  setState(() {});
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Expanded(
                            child: StreamBuilder<QuerySnapshot>(
                              stream: _firestore
                                  .collection(_collectionPath)
                                  .doc(_documentId)
                                  .collection('historique')
                                  .orderBy('date', descending: true)
                                  .limit(10)
                                  .snapshots(),
                              builder: (context, snapshot) {
                                if (snapshot.connectionState ==
                                    ConnectionState.waiting) {
                                  return const Center(
                                      child: CircularProgressIndicator());
                                }

                                if (snapshot.hasError) {
                                  return Text('Erreur: ${snapshot.error}');
                                }

                                if (!snapshot.hasData ||
                                    snapshot.data!.docs.isEmpty) {
                                  return const Center(
                                      child:
                                          Text('Aucun historique disponible'));
                                }

                                return ListView(
                                  children: snapshot.data!.docs.map((doc) {
                                    final data =
                                        doc.data() as Map<String, dynamic>;
                                    final date =
                                        (data['date'] as Timestamp).toDate();
                                    final formattedDate =
                                        '${date.day}/${date.month}/${date.year}';
                                    final type = data['type'];
                                    final value = data['nouvelle_valeur'];
                                    final user = data['utilisateur'];

                                    return _buildHistoryItem(
                                      'Limite de $type modifiée à $value',
                                      formattedDate,
                                      user,
                                    );
                                  }).toList(),
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildLimitCard(String title, int limit, IconData icon, Color color,
      Function(bool) onLimitChange) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  icon,
                  color: color,
                  size: 24,
                ),
              ),
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.remove_circle),
                    color: color,
                    tooltip: 'Diminuer la limite',
                    onPressed: () => onLimitChange(false),
                  ),
                  IconButton(
                    icon: const Icon(Icons.add_circle),
                    color: color,
                    tooltip: 'Augmenter la limite',
                    onPressed: () => onLimitChange(true),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            title.substring(0, 1).toUpperCase() + title.substring(1),
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Limite actuelle: $limit',
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          StreamBuilder<DocumentSnapshot>(
            stream: _firestore
                .collection(_collectionPath)
                .doc(_documentId)
                .snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) {
                return Text(
                  'Chargement...',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                );
              }

              final data = snapshot.data!.data() as Map<String, dynamic>;
              final modificationKey = 'derniere_modification_$title';

              Timestamp? lastModification;
              if (data.containsKey(modificationKey)) {
                lastModification = data[modificationKey] as Timestamp;
              } else if (data.containsKey('derniere_modification')) {
                lastModification = data['derniere_modification'] as Timestamp;
              }

              String dateText = 'Aucune modification';
              if (lastModification != null) {
                final date = lastModification.toDate();
                dateText = '${date.day}/${date.month}/${date.year}';
              }

              return Text(
                'Dernière modification: $dateText',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey[600],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            spreadRadius: 1,
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
        border: Border.all(color: Colors.grey.withOpacity(0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.purple[100],
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              Icons.analytics,
              color: Colors.purple[700],
              size: 24,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Statistiques',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          _buildStatItem('Magasins créés', '$magasinsCreated/$magasinsLimit'),
          const SizedBox(height: 8),
          _buildStatItem(
              'Utilisateurs créés', '$utilisateursCreated/$utilisateursLimit'),
          const SizedBox(height: 8),
          _buildStatItem('Produits créés', '$produitsCreated/$produitsLimit'),
          const SizedBox(height: 16),
          TextButton(
            onPressed: () {
              _loadStatistics();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Statistiques actualisées')),
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: const [
                Icon(Icons.refresh, size: 16),
                SizedBox(width: 4),
                Text('Actualiser'),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 14,
            color: Colors.grey[700],
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryItem(String action, String date, String user) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            margin: const EdgeInsets.only(top: 5),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: Colors.green[700],
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  action,
                  style: const TextStyle(fontWeight: FontWeight.w500),
                ),
                Text(
                  '$date par $user',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey[600],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
