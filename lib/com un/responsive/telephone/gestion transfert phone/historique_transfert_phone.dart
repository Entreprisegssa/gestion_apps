import 'dart:async';

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as firebase_auth;
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/services_transfert.dart';
import 'package:gestion_apps/com%20un/models/model_transfert_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20transfert%20phone/details_transfert_phone.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';

class HistoriqueTransfertPhone extends StatefulWidget {
  const HistoriqueTransfertPhone({Key? key}) : super(key: key);

  @override
  State<HistoriqueTransfertPhone> createState() =>
      _HistoriqueTransfertPhoneState();
}

class _HistoriqueTransfertPhoneState extends State<HistoriqueTransfertPhone> {
  // Constantes
  static const String FILTRE_TOUS = 'Tous';
  static const int DUREE_TRANSFERT_MINUTES = 2;
  static const int INTERVALLE_MAJ_MS = 1000;
  static const int DUREE_TRANSFERT_SECONDES = DUREE_TRANSFERT_MINUTES * 60;

  // Services
  final ServiceTransfert _serviceTransfert = ServiceTransfert();

  // Données de transferts
  List<Map<String, dynamic>> _transferts = [];
  List<Map<String, dynamic>> _tousTransferts = [];
  Map<String, dynamic>? _transfertSelectionne;

  // État UI
  bool _isLoading = true;
  String? _magasinCourantId;
  bool _isFilterVisible = false;
  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isAdmin = false;
  bool _canManageTransfers = false;
  
  // Suivi des transferts en cours d'annulation
  Map<String, bool> _transfertsEnCoursAnnulation = {};
  
  // Filtres
  String _filtreMagasin = FILTRE_TOUS;
  String _filtrePeriode = FILTRE_TOUS;
  String _filtreDirection = 'Tous'; // Options: 'Tous', 'Entrants', 'Sortants'
  
  // Options de filtres
  List<String> _optionsMagasins = [FILTRE_TOUS];
  final List<String> _optionsPeriodes = [
    FILTRE_TOUS,
    'Aujourd\'hui',
    '7 derniers jours',
    '30 derniers jours'
  ];
  final List<String> _optionsDirection = ['Tous', 'Entrants', 'Sortants'];

  // Progression des transferts
  Map<String, double> _progressions = {};
  Map<String, Timer> _timers = {};

  @override
  void initState() {
    super.initState();
    _chargerDonnees();
    _verifierRole();
  }

  @override
  void dispose() {
    // Annuler tous les timers
    _timers.forEach((_, timer) => timer.cancel());
    _timers.clear();
    super.dispose();
  }// Fonctions de gestion des rôles et permissions
  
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
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _canManageTransfers = _roleFlags['canManageTransfers'] ?? false;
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
  
  // Fonctions de gestion des transferts et du filtrage
  
  Future<void> _chargerDonnees() async {
    setState(() => _isLoading = true);

    try {
      // Récupérer l'utilisateur connecté
      final firebase_auth.User? currentUser =
          firebase_auth.FirebaseAuth.instance.currentUser;
      if (currentUser == null) {
        throw Exception('Aucun utilisateur connecté');
      }

      // Récupérer les données utilisateur
      final DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('appsusers')
          .doc(currentUser.uid)
          .get();

      if (!userDoc.exists) {
        throw Exception('Données utilisateur non trouvées');
      }

      final Map<String, dynamic> userData =
          userDoc.data() as Map<String, dynamic>;
      _magasinCourantId = userData['magasinId'] as String?;

      if (_magasinCourantId == null || _magasinCourantId!.isEmpty) {
        throw Exception('Magasin courant non défini');
      }

      // Récupérer les transferts
      final List<Map<String, dynamic>> transfertsRealises =
          await _serviceTransfert
              .getHistoriqueTransfertsRealises(_magasinCourantId!);
      final List<Map<String, dynamic>> transfertsRecus = await _serviceTransfert
          .getHistoriqueTransfertsRecus(_magasinCourantId!);

      // Combiner et trier
      List<Map<String, dynamic>> tousTransferts = [
        ...transfertsRealises,
        ...transfertsRecus
      ];
      tousTransferts.sort((a, b) {
        final Timestamp dateA = a['dateTransfert'] as Timestamp;
        final Timestamp dateB = b['dateTransfert'] as Timestamp;
        return dateB.compareTo(dateA);
      });

      // Extraire les magasins uniques
      Set<String> magasinsUniques = {};
      for (var transfert in tousTransferts) {
        final String? sourceName = transfert['magasinSourceNom'] as String?;
        final String? destName = transfert['magasinDestinationNom'] as String?;

        if (sourceName != null && sourceName.isNotEmpty) {
          magasinsUniques.add(sourceName);
        }
        if (destName != null && destName.isNotEmpty) {
          magasinsUniques.add(destName);
        }
      }

      setState(() {
        _tousTransferts = tousTransferts;
        _transferts = tousTransferts;
        _optionsMagasins = [FILTRE_TOUS, ...magasinsUniques];
        _transfertSelectionne =
            _transferts.isNotEmpty ? _transferts.first : null;
        _isLoading = false;
      });

      _initProgressions();
    } catch (e) {
      print('Erreur lors du chargement des données: $e');
      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur de chargement des données: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
  
  // Fonction pour filtrer les transferts selon les critères sélectionnés
  void _filtrerTransferts() {
    setState(() => _isLoading = true);

    try {
      List<Map<String, dynamic>> transfertsFiltres = List.from(_tousTransferts);

      // Filtre par magasin
      if (_filtreMagasin != FILTRE_TOUS) {
        transfertsFiltres = transfertsFiltres.where((transfert) {
          final String? sourceNom = transfert['magasinSourceNom'] as String?;
          final String? destNom = transfert['magasinDestinationNom'] as String?;

          return sourceNom == _filtreMagasin || destNom == _filtreMagasin;
        }).toList();
      }

      // Filtre par direction (entrant/sortant)
      if (_filtreDirection != 'Tous') {
        transfertsFiltres = transfertsFiltres.where((transfert) {
          final bool estTransfertSortant = transfert['magasinSourceId'] == _magasinCourantId;
          
          if (_filtreDirection == 'Entrants') {
            return !estTransfertSortant; // Uniquement les entrants
          } else {
            return estTransfertSortant; // Uniquement les sortants
          }
        }).toList();
      }

      // Filtre par période
      if (_filtrePeriode != FILTRE_TOUS) {
        final DateTime now = DateTime.now();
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

        transfertsFiltres = transfertsFiltres.where((transfert) {
          final Timestamp? timestamp = transfert['dateTransfert'] as Timestamp?;
          if (timestamp == null) return false;

          final DateTime date = timestamp.toDate();
          return date.isAfter(dateDebut) &&
              date.isBefore(now.add(const Duration(days: 1)));
        }).toList();
      }

      setState(() {
        _transferts = transfertsFiltres;

        // Mise à jour de la sélection si nécessaire
        if (_transfertSelectionne != null) {
          final String? selectedId = _transfertSelectionne!['id'] as String?;
          final bool existsInCurrentList = selectedId != null &&
              _transferts.any((t) => t['id'] == selectedId);

          if (!existsInCurrentList) {
            _transfertSelectionne =
                _transferts.isNotEmpty ? _transferts.first : null;
          }
        }

        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du filtrage des transferts: $e');
      setState(() => _isLoading = false);
    }
  }// Réinitialiser les filtres et recharger les données
  void _reinitialiserFiltres() {
    setState(() {
      _filtreMagasin = FILTRE_TOUS;
      _filtrePeriode = FILTRE_TOUS;
      _filtreDirection = 'Tous';
      _chargerDonnees();
    });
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

  // Fonctions pour gérer les progressions des transferts récents
  
  // Vérifie si un transfert a été créé il y a moins de 2 minutes
  bool _isTransfertRecent(DateTime transfertDate) {
    final DateTime now = DateTime.now();
    final Duration difference = now.difference(transfertDate);
    return difference.inMinutes < DUREE_TRANSFERT_MINUTES;
  }

  // Initialise les barres de progression pour tous les transferts
  void _initProgressions() {
    for (var transfert in _transferts) {
      final String? transfertId = transfert['id'] as String?;
      if (transfertId == null) continue;

      final Timestamp? timestampDate = transfert['dateTransfert'] as Timestamp?;
      if (timestampDate == null) continue;

      final DateTime date = timestampDate.toDate();

      if (_isTransfertRecent(date)) {
        final int elapsedSeconds = DateTime.now().difference(date).inSeconds;
        final double progression =
            (elapsedSeconds / DUREE_TRANSFERT_SECONDES).clamp(0.0, 1.0);

        _progressions[transfertId] = progression;

        if (progression < 1.0) {
          _startProgressionTimer(transfertId, date);
        }
      } else {
        _progressions[transfertId] = 1.0;
      }
    }
  }

  // Démarre un timer pour mettre à jour la progression d'un transfert récent
  void _startProgressionTimer(String transfertId, DateTime transfertDate) {
    // Annule un timer existant s'il y en a un
    _timers[transfertId]?.cancel();

    final DateTime now = DateTime.now();
    final DateTime endTime =
        transfertDate.add(const Duration(minutes: DUREE_TRANSFERT_MINUTES));
    final int remainingMillis = endTime.difference(now).inMilliseconds;

    if (remainingMillis <= 0) {
      setState(() => _progressions[transfertId] = 1.0);
      return;
    }

    final int updateCount = (remainingMillis / INTERVALLE_MAJ_MS).ceil();
    final double progressIncrement =
        (1.0 - (_progressions[transfertId] ?? 0.0)) / updateCount;

    _timers[transfertId] = Timer.periodic(
        const Duration(milliseconds: INTERVALLE_MAJ_MS), (timer) {
      setState(() {
        final double currentValue = _progressions[transfertId] ?? 0.0;
        final DateTime now = DateTime.now();

        if (now.isAfter(endTime)) {
          _progressions[transfertId] = 1.0;
          timer.cancel();
          _timers.remove(transfertId);
        } else {
          _progressions[transfertId] =
              (currentValue + progressIncrement).clamp(0.0, 1.0);
        }
      });
    });
  }

  // Méthode pour afficher les détails d'un transfert
  void _navigateToDetails(Map<String, dynamic> transfert) {
    final modelTransfert = _convertirEnModele(transfert);
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => DetailsTransfertPhone(transfert: modelTransfert),
      ),
    );
  }
  
  // Fonctions pour l'annulation des transferts
  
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

  // Vérifier si un transfert peut être annulé (moins de 24h)
  bool _peutAnnulerTransfert(Map<String, dynamic> transfert) {
    // Si déjà annulé, on ne peut pas l'annuler à nouveau
    if (transfert['annule'] == true) {
      return false;
    }

    // Vérifier la date (moins de 24h)
    final DateTime dateTransfert = (transfert['dateTransfert'] as Timestamp).toDate();
    final DateTime maintenant = DateTime.now();
    final difference = maintenant.difference(dateTransfert);

    return difference.inHours <= 24;
  }// Fonction pour annuler un transfert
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
      final currentUser = firebase_auth.FirebaseAuth.instance.currentUser;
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
          magasinSourceId,
          userData);

      if (result['success']) {
        // Mettre à jour l'UI
        setState(() {
          // Marquer comme annulé dans la liste filtrée
          for (var t in _transferts) {
            if (t['id'] == transfertId) {
              t['annule'] = true;
              t['dateAnnulation'] = Timestamp.now();
            }
          }

          // Faire de même dans la liste complète
          for (var t in _tousTransferts) {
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

    final String sourceNom =
        transfert['magasinSourceNom'] as String? ?? 'Inconnu';
    final String destNom =
        transfert['magasinDestinationNom'] as String? ?? 'Inconnu';

    final Timestamp? timestamp = transfert['dateTransfert'] as Timestamp?;
    final String dateFormatted = timestamp != null
        ? DateFormat('dd/MM/yyyy à HH:mm').format(timestamp.toDate())
        : 'Date inconnue';

    final dynamic produitsList = transfert['produits'];
    final int nombreProduits = produitsList is List ? produitsList.length : 0;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Annuler le transfert',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
          ),
        ),
        content: Container(
          width: MediaQuery.of(context).size.width * 0.6,
          constraints: const BoxConstraints(
            maxWidth: 400,
          ),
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
                  child: const Icon(
                    Icons.delete_forever_outlined,
                    color: Colors.red,
                    size: 40,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Message de confirmation
              const Text(
                'Êtes-vous sûr de vouloir annuler ce transfert :',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.gris,
                ),
              ),

              const SizedBox(height: 8),

              // Détails du transfert en évidence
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
                      'De $sourceNom vers $destNom',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Date: $dateFormatted',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '$nombreProduits produit(s)',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Avertissement sur les produits
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: Colors.orange.withOpacity(0.3),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.warning_amber_rounded,
                      color: Colors.orange,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'L\'annulation restaurera les stocks dans les magasins concernés et changera le statut du transfert à "Annulé".',
                        style: const TextStyle(
                          color: AppColors.gris,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 8),

              // Texte d'avertissement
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
              // Bouton Annuler
              Expanded(
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
                    ),
                    backgroundColor: Colors.grey[200],
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: const Text(
                    'RETOUR',
                    style: TextStyle(
                      color: AppColors.gris,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),

              const SizedBox(width: 16),

              // Bouton Supprimer - CORRIGÉ
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () async {
                    // Fermer d'abord le dialogue
                    Navigator.pop(context);
                    // Annuler le transfert
                    await _annulerTransfert(transfert);
                  },
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: const Text(
                    'ANNULER',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 10,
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
        insetPadding: const EdgeInsets.symmetric(
          horizontal: 20.0,
          vertical: 24.0,
        ),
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
          // Bouton pour afficher/masquer les filtres
          IconButton(
            icon: Icon(
                _isFilterVisible ? Icons.filter_list_off : Icons.filter_list),
            onPressed: () {
              setState(() {
                _isFilterVisible = !_isFilterVisible;
              });
            },
            tooltip: _isFilterVisible
                ? 'Masquer les filtres'
                : 'Afficher les filtres',
          ),
          // Bouton de réinitialisation
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _reinitialiserFiltres,
            tooltip: 'Réinitialiser les filtres',
          ),
        ],
      ),
      body: _isLoading
          ? Center(
              child: CircularProgressIndicator(
                valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange),
              ),
            )
          : Column(
              children: [
                // Section des filtres - conditionnellement visible
                if (_isFilterVisible)
                  Container(
                    padding: const EdgeInsets.all(16),
                    color: Colors.grey.shade100,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Filtre par direction
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                            'Direction',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),
                        
                        Container(
                          height: 45,
                          margin: const EdgeInsets.only(bottom: 16),
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: _optionsDirection.map((option) {
                              bool isSelected = _filtreDirection == option;
                              return Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      _filtreDirection = option;
                                      _filtrerTransferts();
                                    });
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isSelected
                                        ? AppColors.orange
                                        : Colors.white,
                                    foregroundColor: isSelected
                                        ? Colors.white
                                        : Colors.black87,
                                    elevation: isSelected ? 2 : 0,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(
                                        color: isSelected
                                            ? AppColors.orange
                                            : Colors.grey.shade300,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    option,
                                    style: TextStyle(
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        // Filtre par magasin
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                            'Magasin',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),

                        // Conteneur horizontal scrollable pour les filtres de magasin
                        Container(
                          height: 45,
                          margin: const EdgeInsets.only(bottom: 16),
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: _optionsMagasins.map((option) {
                              bool isSelected = _filtreMagasin == option;
                              return Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      _filtreMagasin = option;
                                      _filtrerTransferts();
                                    });
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isSelected
                                        ? AppColors.orange
                                        : Colors.white,
                                    foregroundColor: isSelected
                                        ? Colors.white
                                        : Colors.black87,
                                    elevation: isSelected ? 2 : 0,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(
                                        color: isSelected
                                            ? AppColors.orange
                                            : Colors.grey.shade300,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    option,
                                    style: TextStyle(
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),

                        // Filtre par période
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8.0),
                          child: Text(
                            'Période',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.grey.shade700,
                              fontSize: 14,
                            ),
                          ),
                        ),

                        // Conteneur horizontal scrollable pour les filtres de période
                        Container(
                          height: 45,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: _optionsPeriodes.map((option) {
                              bool isSelected = _filtrePeriode == option;
                              return Padding(
                                padding: const EdgeInsets.only(right: 10),
                                child: ElevatedButton(
                                  onPressed: () {
                                    setState(() {
                                      _filtrePeriode = option;
                                      _filtrerTransferts();
                                    });
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: isSelected
                                        ? AppColors.orange
                                        : Colors.white,
                                    foregroundColor: isSelected
                                        ? Colors.white
                                        : Colors.black87,
                                    elevation: isSelected ? 2 : 0,
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 16),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                      side: BorderSide(
                                        color: isSelected
                                            ? AppColors.orange
                                            : Colors.grey.shade300,
                                        width: 1,
                                      ),
                                    ),
                                  ),
                                  child: Text(
                                    option,
                                    style: TextStyle(
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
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

                // Liste des transferts
                Expanded(
                  child: _transferts.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.inbox,
                                size: 64,
                                color: Colors.grey.shade400,
                              ),
                              const SizedBox(height: 16),
                              Text(
                                'Aucun transfert trouvé',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Essayez de modifier vos filtres',
                                style: TextStyle(
                                  color: Colors.grey.shade500,
                                  fontSize: 14,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: _transferts.length,
                          padding: const EdgeInsets.only(bottom: 16),
                          itemBuilder: (context, index) {
                            final transfert = _transferts[index];
                            final Timestamp? timestamp =
                                transfert['dateTransfert'] as Timestamp?;
                            final DateTime date =
                                timestamp?.toDate() ?? DateTime.now();

                            final String sourceNom =
                                transfert['magasinSourceNom'] as String? ??
                                    "Inconnu";
                            final String destinationNom =
                                transfert['magasinDestinationNom'] as String? ??
                                    "Inconnu";
                            final String? transfertId =
                                transfert['id'] as String?;

                            // Déterminer si c'est un transfert sortant ou entrant
                            final bool estTransfertSortant =
                                transfert['magasinSourceId'] ==
                                    _magasinCourantId;

                            // Statut et progression
                            String statut = transfert['annule'] == true 
                                ? 'Annulé' 
                                : 'Terminé';
                            double progression = 1.0;
                            
                            // Vérifier si le transfert est en cours d'annulation
                            bool isLoading = false;
                            if (transfertId != null) {
                              isLoading = _isTransfertEnCoursAnnulation(transfertId);
                              progression = _progressions[transfertId] ?? 1.0;
                              if (_isTransfertRecent(date) && transfert['annule'] != true) {
                                statut = 'En cours';
                              }
                            }

                            // Vérifie si le transfert peut être annulé
                            bool annulationPossible = _peutAnnulerTransfert(transfert) &&
                                (_isAdmin || _canManageTransfers);

                            // Nombre de produits
                            final dynamic produitsList = transfert['produits'];
                            final int nombreProduits =
                                produitsList is List ? produitsList.length : 0;

                            return ModelTransfertMobile(
                              magasinSource: sourceNom,
                              magasinDestination: destinationNom,
                              nombreProduits: nombreProduits,
                              statut: statut,
                              progression: progression,
                              dateHeure: date,
                              estTransfertSortant: estTransfertSortant,
                              isLoading: isLoading,
                              annulationPossible: annulationPossible,
                              onTap: () {
                                _navigateToDetails(transfert);
                              },
                              onDetails: () {
                                _navigateToDetails(transfert);
                              },
                              onAnnuler: annulationPossible && !isLoading
                                  ? () => _showDeleteTransfertConfirmation(transfert)
                                  : null,
                            );
                          },
                        ),
                ),
              ],
            ),
    );
  }
}