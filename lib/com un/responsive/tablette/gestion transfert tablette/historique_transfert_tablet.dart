import 'dart:async';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/services_transfert.dart';
import 'package:gestion_apps/com%20un/models/model_ligne_de_filtre.dart';
import 'package:gestion_apps/com%20un/models/model_transfert_produit_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/details_transfert_tablet.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class HistoriqueTransfertTablet extends StatefulWidget {
  const HistoriqueTransfertTablet({Key? key}) : super(key: key);

  @override
  State<HistoriqueTransfertTablet> createState() =>
      _HistoriqueTransfertTabletState();
}

class _HistoriqueTransfertTabletState extends State<HistoriqueTransfertTablet>
    with SingleTickerProviderStateMixin {
  final ServiceTransfert _serviceTransfert = ServiceTransfert();

  // Listes séparées pour les transferts sortants et entrants
  List<Map<String, dynamic>> _transfertsSortants = [];
  List<Map<String, dynamic>> _transfertsEntrants = [];

  // Listes pour le filtrage
  List<Map<String, dynamic>> _tousSortants = [];
  List<Map<String, dynamic>> _tousEntrants = [];

  Map<String, dynamic>? _transfertSelectionne;
  bool _isLoading = true;
  String? _magasinCourantId;
  String? _magasinCourantNom;
  OverlayEntry? _overlayEntry;

  // Suivi des transferts en cours d'annulation
  Map<String, bool> _transfertsEnCoursAnnulation = {};

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageTransfers = false;

  // Filtres
  String _filtreMagasin = 'Tous';
  String _filtrePeriode = 'Tous';

  // TabController pour la navigation entre sortants et entrants
  late TabController _tabController;

  // Progression
  Map<String, double> _progressions = {};
  Map<String, Timer> _timers = {};

  // Liste des options de filtres
  List<String> _optionsMagasins = ['Tous'];
  final List<String> _optionsPeriodes = [
    'Tous',
    'Aujourd\'hui',
    '7 derniers jours',
    '30 derniers jours'
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _tabController.addListener(() {
      // Actualiser la sélection en fonction de l'onglet actif
      if (_tabController.indexIsChanging) {
        setState(() {
          // Réinitialiser la sélection lors du changement d'onglet
          _transfertSelectionne = null;
        });
      }
    });

    _chargerDonnees();
    _verifierRole();
  }

  @override
  void dispose() {
    _timers.forEach((_, timer) => timer.cancel());
    _tabController.dispose();
    _overlayEntry?.remove();
    super.dispose();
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
          'canManageTransfers': false,
        };
      }

      // Mettre à jour les variables principales
      if (mounted) {
        setState(() {
          _isAdmin = _roleFlags['isAdmin'] ?? false;
          _canManageTransfers = _roleFlags['canManageTransfers'] ?? false;
        });
      }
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

  Future<void> _chargerDonnees() async {
    setState(() => _isLoading = true);

    try {
      // Récupérer l'utilisateur connecté
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('Aucun utilisateur connecté');
      }

      // Récupérer les données utilisateur
      final userDoc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(currentUser.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception('Données utilisateur non trouvées');
      }

      final userData = userDoc.data() as Map<String, dynamic>;
      _magasinCourantId = userData['magasinId'];

      // Récupérer le nom du magasin courant
      if (_magasinCourantId != null && _magasinCourantId!.isNotEmpty) {
        final magasinDoc = await FirebaseFirestore.instance
            .collection('magasins')
            .doc(_magasinCourantId)
            .get();
        if (magasinDoc.exists) {
          _magasinCourantNom =
              (magasinDoc.data() as Map<String, dynamic>)['nom'];
        }
      }

      if (_magasinCourantId == null || _magasinCourantId!.isEmpty) {
        throw Exception('Magasin courant non défini');
      }

      // Récupérer les transferts (séparés en deux listes)
      final transfertsSortants = await _serviceTransfert
          .getHistoriqueTransfertsRealises(_magasinCourantId!);
      final transfertsEntrants = await _serviceTransfert
          .getHistoriqueTransfertsRecus(_magasinCourantId!);

      // Extraire les magasins uniques pour les filtres
      Set<String> magasinsUniques = {};

      // Ajouter les magasins des transferts sortants
      for (var transfert in transfertsSortants) {
        if (transfert['magasinDestinationNom'] != null) {
          magasinsUniques.add(transfert['magasinDestinationNom']);
        }
      }

      // Ajouter les magasins des transferts entrants
      for (var transfert in transfertsEntrants) {
        if (transfert['magasinSourceNom'] != null) {
          magasinsUniques.add(transfert['magasinSourceNom']);
        }
      }

      if (mounted) {
        setState(() {
          _tousSortants = transfertsSortants;
          _tousEntrants = transfertsEntrants;
          _transfertsSortants = transfertsSortants;
          _transfertsEntrants = transfertsEntrants;
          _optionsMagasins = ['Tous', ...magasinsUniques];

          // Sélectionner le premier transfert s'il existe
          _transfertSelectionne = _tabController.index == 0
              ? (_transfertsSortants.isNotEmpty
                  ? _transfertsSortants.first
                  : null)
              : (_transfertsEntrants.isNotEmpty
                  ? _transfertsEntrants.first
                  : null);

          _isLoading = false;
        });

        _initProgressions();
      }
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur de chargement des données: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  // Fonction pour convertir Map<String, dynamic> en ModelProduitTransfertMagasin
  ModelProduitTransfertMagasin _convertirEnModele(
      Map<String, dynamic> transfert) {
    // Création d'une liste de ModelProduitTransfert à partir des produits dans le Map
    List<ModelProduitTransfert> produits = [];

    final dynamic produitsList = transfert['produits'];
    if (produitsList is List) {
      for (var produit in produitsList) {
        produits.add(ModelProduitTransfert(
          idProduit: produit['idProduit'] as String? ?? '',
          nomProduit: produit['produitNom'] as String? ?? 'Produit inconnu',
          qte: (produit['quantite'] ?? 0).toString(),
          prixAchat: (produit['prixAchat'] as num?)?.toDouble() ?? 0.0,
          prixVente: (produit['prixVente'] as num?)?.toDouble() ?? 0.0,
        ));
      }
    }

    // Création et retour du modèle
    return ModelProduitTransfertMagasin(
      idTransfert: transfert['id'] as String? ?? '',
      nomMagasin: transfert['magasinSourceNom'] as String? ?? 'Magasin inconnu',
      idMagasin: transfert['magasinSourceId'] as String? ?? '',
      dateTransfert: transfert['dateTransfert'] as Timestamp,
      produits: produits,
    );
  }

  // Vérifier si un transfert est récent (moins de 2 minutes)
  bool _isTransfertRecent(DateTime transfertDate) {
    final now = DateTime.now();
    final difference = now.difference(transfertDate);
    return difference.inMinutes < 2;
  }

  // Vérifier si un transfert peut être annulé (moins de 24h)
  bool _peutAnnulerTransfert(Map<String, dynamic> transfert) {
    // Si déjà annulé, on ne peut pas l'annuler à nouveau
    if (transfert['annule'] == true) {
      return false;
    }

    // Vérifier la date (moins de 24h)
    final DateTime dateTransfert =
        (transfert['dateTransfert'] as Timestamp).toDate();
    final DateTime maintenant = DateTime.now();
    final difference = maintenant.difference(dateTransfert);

    return difference.inHours <= 24;
  }

  void _initProgressions() {
    // Initialiser les progressions pour les transferts sortants
    for (var transfert in _transfertsSortants) {
      _initProgressionPourTransfert(transfert);
    }

    // Initialiser les progressions pour les transferts entrants
    for (var transfert in _transfertsEntrants) {
      _initProgressionPourTransfert(transfert);
    }
  }

  void _initProgressionPourTransfert(Map<String, dynamic> transfert) {
    final date = (transfert['dateTransfert'] as Timestamp).toDate();
    final transfertId = transfert['id'];

    if (_isTransfertRecent(date)) {
      final elapsedSeconds = DateTime.now().difference(date).inSeconds;
      final totalDurationInSeconds = 120; // 2 minutes
      double progression =
          (elapsedSeconds / totalDurationInSeconds).clamp(0.0, 1.0);

      _progressions[transfertId] = progression;

      if (progression < 1.0) {
        _startProgressionTimer(transfertId, date);
      }
    } else {
      _progressions[transfertId] = 1.0;
    }
  }

  void _startProgressionTimer(String transfertId, DateTime transfertDate) {
    _timers[transfertId]?.cancel();

    final now = DateTime.now();
    final twoMinutesAfterCreation =
        transfertDate.add(const Duration(minutes: 2));
    final remainingMillis =
        twoMinutesAfterCreation.difference(now).inMilliseconds;

    if (remainingMillis <= 0) {
      setState(() => _progressions[transfertId] = 1.0);
      return;
    }

    const updateIntervalMs = 1000;
    final updateCount = (remainingMillis / updateIntervalMs).ceil();
    final progressIncrement =
        (1.0 - (_progressions[transfertId] ?? 0.0)) / updateCount;

    _timers[transfertId] =
        Timer.periodic(const Duration(milliseconds: updateIntervalMs), (timer) {
      if (mounted) {
        setState(() {
          final currentValue = _progressions[transfertId] ?? 0.0;
          final now = DateTime.now();

          if (now.isAfter(twoMinutesAfterCreation)) {
            _progressions[transfertId] = 1.0;
            timer.cancel();
            _timers.remove(transfertId);
          } else {
            _progressions[transfertId] =
                (currentValue + progressIncrement).clamp(0.0, 1.0);
          }
        });
      } else {
        timer.cancel();
        _timers.remove(transfertId);
      }
    });
  }

  void _filtrerTransferts() {
    setState(() => _isLoading = true);

    try {
      // Filtrer les transferts sortants
      List<Map<String, dynamic>> sortantsFiltres = List.from(_tousSortants);
      // Filtrer les transferts entrants
      List<Map<String, dynamic>> entrantsFiltres = List.from(_tousEntrants);

      // Appliquer le filtre par magasin
      if (_filtreMagasin != 'Tous') {
        // Pour les sortants - filtrer par magasin destination
        sortantsFiltres = sortantsFiltres.where((transfert) {
          return transfert['magasinDestinationNom'] == _filtreMagasin;
        }).toList();

        // Pour les entrants - filtrer par magasin source
        entrantsFiltres = entrantsFiltres.where((transfert) {
          return transfert['magasinSourceNom'] == _filtreMagasin;
        }).toList();
      }

      // Appliquer le filtre par période
      if (_filtrePeriode != 'Tous') {
        final now = DateTime.now();
        DateTime dateDebut;

        switch (_filtrePeriode) {
          case 'Aujourd\'hui':
            dateDebut = DateTime(now.year, now.month, now.day);
            break;
          case '7 derniers jours':
            dateDebut = now.subtract(const Duration(days: 7));
            break;
          case '30 derniers jours':
            dateDebut = now.subtract(const Duration(days: 30));
            break;
          default:
            dateDebut = DateTime(2000);
        }

        // Filtrer les sortants par date
        sortantsFiltres = sortantsFiltres.where((transfert) {
          final date = (transfert['dateTransfert'] as Timestamp).toDate();
          return date.isAfter(dateDebut) &&
              date.isBefore(now.add(const Duration(days: 1)));
        }).toList();

        // Filtrer les entrants par date
        entrantsFiltres = entrantsFiltres.where((transfert) {
          final date = (transfert['dateTransfert'] as Timestamp).toDate();
          return date.isAfter(dateDebut) &&
              date.isBefore(now.add(const Duration(days: 1)));
        }).toList();
      }

      setState(() {
        _transfertsSortants = sortantsFiltres;
        _transfertsEntrants = entrantsFiltres;

        // Mettre à jour la sélection si nécessaire
        if (_transfertSelectionne != null) {
          bool selectionTrouvee = false;

          // Vérifier si la sélection est dans la liste active
          if (_tabController.index == 0) {
            selectionTrouvee = _transfertsSortants
                .any((t) => t['id'] == _transfertSelectionne!['id']);
            if (!selectionTrouvee && _transfertsSortants.isNotEmpty) {
              _transfertSelectionne = _transfertsSortants.first;
            }
          } else {
            selectionTrouvee = _transfertsEntrants
                .any((t) => t['id'] == _transfertSelectionne!['id']);
            if (!selectionTrouvee && _transfertsEntrants.isNotEmpty) {
              _transfertSelectionne = _transfertsEntrants.first;
            }
          }

          // Si rien n'est trouvé, réinitialiser la sélection
          if (!selectionTrouvee && _transfertSelectionne != null) {
            _transfertSelectionne = null;
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du filtrage des transferts: $e');
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du filtrage: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  // Mettre à jour l'état d'un transfert en cours d'annulation
  void _setTransfertEnCoursAnnulation(String transfertId, bool enCours) {
    setState(() {
      _transfertsEnCoursAnnulation[transfertId] = enCours;
    });
  }

  // Vérifier si un transfert est en cours d'annulation
  bool _isTransfertEnCoursAnnulation(String transfertId) {
    return _transfertsEnCoursAnnulation[transfertId] ?? false;
  }

  // FONCTION AMÉLIORÉE: Annuler un transfert
  Future<void> _annulerTransfert(Map<String, dynamic> transfert) async {
    // Vérifier les permissions
    bool canManage = _isAdmin || _canManageTransfers;
    if (!canManage) {
      _afficherMessagePermission();
      return;
    }

    final String transfertId = transfert['id'];

    // Vérifier à nouveau si l'annulation est possible
    if (!_peutAnnulerTransfert(transfert)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce transfert ne peut plus être annulé (plus de 24h)'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    try {
      // Récupérer l'utilisateur courant
      final currentUser = FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('Aucun utilisateur connecté');
      }

      // Récupérer les données utilisateur pour le service
      final userDoc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(currentUser.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception('Données utilisateur non trouvées');
      }

      final userData = userDoc.data() as Map<String, dynamic>;

      // Marquer le transfert comme en cours d'annulation
      _setTransfertEnCoursAnnulation(transfertId, true);

      // IMPORTANT: Utiliser le magasin SOURCE pour l'annulation, pas le magasin courant
      final String magasinSourceId = transfert['magasinSourceId'];

      // Appeler le service pour annuler le transfert
      final result = await _serviceTransfert.annulerTransfert(
          transfertId,
          magasinSourceId, // Utiliser le magasin source, pas le magasin courant
          userData);

      if (result['success']) {
        // Mettre à jour l'UI
        setState(() {
          // Marquer comme annulé dans les deux listes
          for (var t in _transfertsSortants) {
            if (t['id'] == transfertId) {
              t['annule'] = true;
              t['dateAnnulation'] = Timestamp.now();
            }
          }

          for (var t in _transfertsEntrants) {
            if (t['id'] == transfertId) {
              t['annule'] = true;
              t['dateAnnulation'] = Timestamp.now();
            }
          }

          // Faire de même dans les listes complètes
          for (var t in _tousSortants) {
            if (t['id'] == transfertId) {
              t['annule'] = true;
              t['dateAnnulation'] = Timestamp.now();
            }
          }

          for (var t in _tousEntrants) {
            if (t['id'] == transfertId) {
              t['annule'] = true;
              t['dateAnnulation'] = Timestamp.now();
            }
          }
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${result['message']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      print('Erreur lors de l\'annulation du transfert: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      // Fin de l'état d'annulation
      _setTransfertEnCoursAnnulation(transfertId, false);
    }
  }

  // Afficher le dialogue de confirmation d'annulation
  void _showDeleteTransfertConfirmation(Map<String, dynamic> transfert) {
    // Vérifier les permissions
    bool canManage = _isAdmin || _canManageTransfers;
    if (!canManage) {
      _afficherMessagePermission();
      return;
    }

    // Vérifier si le transfert peut être annulé
    if (!_peutAnnulerTransfert(transfert)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Ce transfert ne peut plus être annulé (plus de 24h)'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Annuler le transfert',
          style: TextStyle(fontWeight: FontWeight.bold, color: AppColors.gris),
        ),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.6,
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icône d'avertissement
              Center(
                child: Container(
                  width: 70,
                  height: 70,
                  decoration: BoxDecoration(
                    color: Colors.red.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.delete_forever_outlined,
                      color: Colors.red, size: 40),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Êtes-vous sûr de vouloir annuler ce transfert :',
                style: TextStyle(fontSize: 16, color: AppColors.gris),
              ),
              const SizedBox(height: 8),

              // Détails du transfert
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.grey.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      'De ${transfert['magasinSourceNom']} vers ${transfert['magasinDestinationNom']}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Date: ${DateFormat('dd/MM/yyyy à HH:mm').format((transfert['dateTransfert'] as Timestamp).toDate())}',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey.shade700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${(transfert['produits'] as List).length} produit(s)',
                      textAlign: TextAlign.center,
                      style:
                          TextStyle(fontSize: 14, color: Colors.grey.shade700),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Avertissement
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                      color: Colors.orange.withOpacity(0.3), width: 1),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.warning_amber_rounded,
                        color: Colors.orange, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'L\'annulation restaurera les stocks dans les magasins concernés et changera le statut du transfert à "Annulé".',
                        style: const TextStyle(color: AppColors.gris),
                      ),
                    ),
                  ],
                ),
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
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              // Bouton Retour
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                  child: const Text(
                    'RETOUR',
                    style: TextStyle(
                        color: AppColors.gris, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 16),

              // Bouton Annuler
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Fermer d'abord le dialogue
                    Navigator.pop(context);
                    // Annuler le transfert
                    await _annulerTransfert(transfert);
                  },
                  icon: const Icon(Icons.delete_outline,
                      color: Colors.white, size: 18),
                  label: const Text(
                    'ANNULER',
                    style: TextStyle(
                        color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 10),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Historique des Transferts'),
        backgroundColor: AppColors.orange,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () {
              setState(() {
                _filtreMagasin = 'Tous';
                _filtrePeriode = 'Tous';
                _chargerDonnees();
              });
            },
            tooltip: 'Actualiser',
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(
              icon: Icon(Icons.arrow_outward),
              text: 'Transferts Sortants',
            ),
            Tab(
              icon: Icon(Icons.arrow_downward),
              text: 'Transferts Entrants',
            ),
          ],
          labelColor: Colors.white,
          indicatorColor: Colors.white,
        ),
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
              ),
            )
          : Column(
              children: [
                // Section des filtres
                Container(
                  padding:
                      const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  color: Colors.grey.shade100,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Text(
                          'Filtres',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                            fontSize: 14,
                          ),
                        ),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.start,
                        children: [
                          // Filtre par magasin
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: Text(
                                    'Magasin',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                ListeDesFiltres(
                                  options: _optionsMagasins,
                                  selectedOption: _filtreMagasin,
                                  onOptionSelected: (String value) {
                                    setState(() {
                                      _filtreMagasin = value;
                                      _filtrerTransferts();
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 5),
                          // Filtre par période
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 4.0),
                                  child: Text(
                                    'Période',
                                    style: TextStyle(
                                      color: Colors.grey.shade600,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                                ListeDesFiltres(
                                  options: _optionsPeriodes,
                                  selectedOption: _filtrePeriode,
                                  onOptionSelected: (String value) {
                                    setState(() {
                                      _filtrePeriode = value;
                                      _filtrerTransferts();
                                    });
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Corps principal avec TabBarView
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      // Onglet des transferts sortants
                      _buildTransfertsView(_transfertsSortants, true),

                      // Onglet des transferts entrants
                      _buildTransfertsView(_transfertsEntrants, false),
                    ],
                  ),
                ),
              ],
            ),
    );
  }

  // Créer la vue pour chaque type de transfert
  Widget _buildTransfertsView(
      List<Map<String, dynamic>> transferts, bool estSortant) {
    return transferts.isEmpty
        ? Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  estSortant ? Icons.arrow_outward : Icons.arrow_downward,
                  size: 64,
                  color: Colors.grey.shade300,
                ),
                const SizedBox(height: 16),
                Text(
                  'Aucun transfert ${estSortant ? "sortant" : "entrant"} trouvé',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Les transferts ${estSortant ? "sortants" : "entrants"} apparaîtront ici',
                  style: TextStyle(
                    color: Colors.grey.shade500,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          )
        : ListView.builder(
            itemCount: transferts.length,
            itemBuilder: (context, index) {
              final transfert = transferts[index];
              final transfertId = transfert['id'];
              final date = (transfert['dateTransfert'] as Timestamp).toDate();

              // Informations des magasins
              String sourceNom = transfert['magasinSourceNom'] ?? "Inconnu";
              String destinationNom =
                  transfert['magasinDestinationNom'] ?? "Inconnu";

              // Statut et progression
              String statut =
                  transfert['annule'] == true ? 'Annulé' : 'Terminé';
              double progression = _progressions[transfertId] ?? 1.0;

              if (_isTransfertRecent(date) && transfert['annule'] != true) {
                statut = 'En cours';
              }

              // Nombre de produits
              int nombreProduits = 0;
              if (transfert['produits'] != null) {
                nombreProduits = (transfert['produits'] as List).length;
              }

              // Vérifier si l'annulation est possible
              bool annulationPossible = _peutAnnulerTransfert(transfert);

              // État de chargement
              bool isLoading = _isTransfertEnCoursAnnulation(transfertId);

              return InkWell(
                onTap: () {
                  setState(() {
                    _transfertSelectionne = transfert;
                  });
                  _showDetailsPanel(_convertirEnModele(transfert));
                },
                child: Container(
                  decoration: BoxDecoration(
                    color: _transfertSelectionne != null &&
                            _transfertSelectionne!['id'] == transfertId
                        ? (estSortant
                            ? Colors.orange.withOpacity(0.1)
                            : Colors.blue.withOpacity(0.1))
                        : Colors.transparent,
                    border: Border(
                      left: BorderSide(
                        color: _transfertSelectionne != null &&
                                _transfertSelectionne!['id'] == transfertId
                            ? (estSortant ? Colors.orange : Colors.blue)
                            : Colors.transparent,
                        width: 4,
                      ),
                    ),
                  ),
                  child: ModelTransfertOrdiTablet(
                    magasinSource: sourceNom,
                    magasinDestination: destinationNom,
                    nombreProduits: nombreProduits,
                    statut: statut,
                    progression: progression,
                    dateHeure: date,
                    estTransfertSortant: estSortant,
                    isLoading: isLoading,
                    annulationPossible: annulationPossible,
                    onTap: () {
                      setState(() {
                        _transfertSelectionne = transfert;
                      });
                      _showDetailsPanel(_convertirEnModele(transfert));
                    },
                    onDetails: () {
                      setState(() {
                        _transfertSelectionne = transfert;
                      });
                      _showDetailsPanel(_convertirEnModele(transfert));
                    },
                    onAnnuler: !annulationPossible || isLoading
                        ? null
                        : () => _showDeleteTransfertConfirmation(transfert),
                  ),
                ),
              );
            },
          );
  }

  // Fonction pour afficher le panneau de détails dans un overlay
  void _showDetailsPanel(ModelProduitTransfertMagasin transfert) {
    // Fermer tout overlay existant d'abord
    _overlayEntry?.remove();
    _overlayEntry = null;

    // Créer un nouvel overlay
    _overlayEntry = OverlayEntry(
      builder: (context) => Stack(
        children: [
          // Overlay semi-transparent sur la partie gauche
          Positioned(
            left: 0,
            top: 0,
            width: MediaQuery.of(context).size.width * 0.5, // 50% de l'écran
            height: MediaQuery.of(context).size.height,
            child: GestureDetector(
              onTap: () {
                // La fermeture est gérée par le DetailsTransfertTablet
              },
              child: Container(
                color: Colors.black.withOpacity(0.3),
              ),
            ),
          ),

          // Panneau de détails du transfert
          DetailsTransfertTablet(
            transfert: {
              'id': transfert.idTransfert,
              'magasinSourceNom': transfert.nomMagasin,
              'magasinSourceId': transfert.idMagasin,
              'dateTransfert': transfert.dateTransfert,
              'produits': transfert.produits
                  .map((produit) => {
                        'idProduit': produit.idProduit,
                        'produitNom': produit.nomProduit,
                        'quantite': produit.qte,
                        'prixAchat': produit.prixAchat,
                        'prixVente': produit.prixVente,
                      })
                  .toList(),
            },
            onClose: () {
              // Cette fonction est appelée une fois l'animation de fermeture terminée
              _overlayEntry?.remove();
              _overlayEntry = null;
            },
          ),
        ],
      ),
    );

    // Ajouter l'overlay à l'arbre des widgets
    Overlay.of(context).insert(_overlayEntry!);
  }
}
