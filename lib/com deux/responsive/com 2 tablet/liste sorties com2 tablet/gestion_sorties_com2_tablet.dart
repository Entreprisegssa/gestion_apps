import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_sorties.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/liste%20sorties%20com2%20ordi/annuler_sorties_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/liste%20sorties%20com2%20ordi/imprimer_sorties.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/liste%20sorties%20com2%20ordi/liste_sorties_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20tablet/liste%20sorties%20com2%20tablet/voir_sorties_tablet.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionSortiesCom2Tablet extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;

  const GestionSortiesCom2Tablet({
    super.key,
    required this.userData,
    required this.magasinId,
  });

  @override
  State<GestionSortiesCom2Tablet> createState() =>
      _GestionSortiesCom2TabletState();
}

class _GestionSortiesCom2TabletState extends State<GestionSortiesCom2Tablet> {
  final ServiceSortieProduitscom2 _serviceSortie = ServiceSortieProduitscom2();

  List<SortieStockcom2> _sortiesAffichees = [];
  bool _isLoading = true;
  String _errorMessage = '';

  // Contrôleur pour le champ de recherche
  final TextEditingController _rechercheController = TextEditingController();

  // Dates pour le filtre de période
  DateTime? _dateDebut;
  DateTime? _dateFin;

  // Variables de filtrage
  String _selectedFilter = 'Toutes';
  String _searchQuery = '';

  // ===== DONNÉES UTILISATEUR ET MAGASIN =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _magasinId;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    _chargerSorties();
    _initializeUserData();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  void _initializeUserData() {
    _userData = widget.userData;
    _magasinId = widget.magasinId;

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print(
        '🏪 Gestion sorties Com2 tablette initialisée pour magasin ID: $_magasinId');
    _loadMagasinName();
  }

  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {});
        }
      } catch (e) {
        print('❌ Erreur récupération nom magasin: $e');
        _nomMagasin = 'Magasin $_magasinId';
        if (mounted) {
          setState(() {});
        }
      }
    } else {
      _nomMagasin = 'Magasin Inconnu';
      if (mounted) {
        setState(() {});
      }
    }
  }

  Future<void> _chargerSorties() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      print(
          '🔄 Début chargement sorties Com2 pour magasin: ${widget.magasinId}');

      List<SortieStockcom2> sorties = [];

      try {
        print('🏪 Chargement sorties Com2 pour magasin: ${widget.magasinId}');
        sorties = await _serviceSortie.getHistoriqueSortiesByMagasin(
          idMagasin: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
          limit: 100,
        );
      } catch (e) {
        print('⚠️ Erreur chargement sorties Com2: $e');
        throw e;
      }

      if (mounted) {
        setState(() {
          _sortiesAffichees = sorties;
          _isLoading = false;
        });

        print(
            '🏪 ${sorties.length} sortie(s) Com2 chargée(s) pour le magasin ${widget.magasinId}');

        if (sorties.isNotEmpty) {
          print('📋 Première sortie: ${sorties.first.codeSortie}');
        } else {
          print(
              '📋 Aucune sortie Com2 trouvée pour le magasin ${widget.magasinId}');
        }
      }
    } catch (e) {
      print('❌ Erreur chargement sorties Com2 magasin ${widget.magasinId}: $e');
      if (mounted) {
        setState(() {
          _errorMessage =
              'Erreur lors du chargement des sorties: ${e.toString()}';
          _isLoading = false;
          _sortiesAffichees = [];
        });
      }
    }
  }

  // Filtrer les sorties selon les critères
  List<SortieStockcom2> _getFilteredSorties() {
    List<SortieStockcom2> filteredSorties = List.from(_sortiesAffichees);

    // Filtre par recherche textuelle
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filteredSorties = filteredSorties.where((sortie) {
        return sortie.codeSortie.toLowerCase().contains(query) ||
            (sortie.destinataire?.toLowerCase().contains(query) ?? false) ||
            (sortie.numeroCommande?.toLowerCase().contains(query) ?? false) ||
            sortie.produits.any((produit) =>
                produit['nomProduit']?.toLowerCase().contains(query) ?? false);
      }).toList();
    }

    // Filtre par catégorie
    if (_selectedFilter != 'Toutes') {
      final maintenant = DateTime.now();
      final debutJour =
          DateTime(maintenant.year, maintenant.month, maintenant.day);
      final debutSemaine =
          maintenant.subtract(Duration(days: maintenant.weekday - 1));
      final debutMois = DateTime(maintenant.year, maintenant.month, 1);

      switch (_selectedFilter) {
        case 'Valides':
          filteredSorties = filteredSorties.where((s) => s.isValide).toList();
          break;
        case 'Annulées':
          filteredSorties = filteredSorties.where((s) => !s.isValide).toList();
          break;
        case 'Aujourd\'hui':
          filteredSorties = filteredSorties
              .where((s) => s.dateSortie.toDate().isAfter(debutJour))
              .toList();
          break;
        case 'Cette semaine':
          filteredSorties = filteredSorties
              .where((s) => s.dateSortie.toDate().isAfter(debutSemaine))
              .toList();
          break;
        case 'Ce mois':
          filteredSorties = filteredSorties
              .where((s) => s.dateSortie.toDate().isAfter(debutMois))
              .toList();
          break;
        case 'Grosses sorties (>100)':
          filteredSorties =
              filteredSorties.where((s) => s.quantiteTotale > 100).toList();
          break;
        case 'Moyennes sorties (10-100)':
          filteredSorties = filteredSorties
              .where((s) => s.quantiteTotale >= 10 && s.quantiteTotale <= 100)
              .toList();
          break;
        case 'Petites sorties (<10)':
          filteredSorties =
              filteredSorties.where((s) => s.quantiteTotale < 10).toList();
          break;
      }
    }

    return filteredSorties;
  }

  // Gérer les changements de recherche
  void _onSearchChanged(String query) {
    setState(() {
      _searchQuery = query;
    });
  }

  // Gérer les changements de filtre
  void _onFilterChanged(String filter) {
    setState(() {
      _selectedFilter = filter;
    });
  }

  // Rafraîchir la liste
  void _onRefresh() {
    _chargerSorties();
  }

  // Sélectionner une sortie pour navigation tablette
  void _onSortieTap(SortieStockcom2 sortie) {
    print(
        '📱 Navigation vers détails sortie Com2 tablette: ${sortie.codeSortie}');

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => VoirSortiesTabletCom2(
          sortie: sortie,
          onScreenOpen: () {
            print('📱 Écran détails sortie Com2 tablette ouvert');
          },
          onScreenClose: () {
            print('📱 Écran détails sortie Com2 tablette fermé');
          },
        ),
      ),
    );
  }

  // Gérer les actions du menu contextuel
  void _onMenuAction(String action, SortieStockcom2 sortie) {
    print('🎯 Action reçue: "$action" pour sortie Com2 ${sortie.codeSortie}');
    print('🏪 Magasin: ${sortie.nomMagasin} (${sortie.idMagasin})');
    print('✅ Sortie valide: ${sortie.isValide}');

    try {
      switch (action) {
        case 'details':
          print('👁️ ACTION: Affichage des détails tablette Com2');
          _voirDetailsSortie(sortie);
          break;

        case 'imprimer':
          print('🖨️ ACTION: Impression PDF Com2');
          _imprimerSortie(sortie);
          break;

        case 'annuler':
          print('❌ ACTION: Annulation de la sortie Com2');
          _annulerSortie(sortie);
          break;

        default:
          print('⚠️ Action inconnue: "$action"');
          _afficherMessageErreur('Action "$action" non reconnue');
          return;
      }

      print('✅ Action "$action" exécutée avec succès');
    } catch (e, stack) {
      print('❌ ERREUR dans _onMenuAction:');
      print('   Action: $action');
      print('   Sortie: ${sortie.codeSortie}');
      print('   Erreur: $e');
      print('   Stack: $stack');

      _afficherMessageErreur('Erreur lors de l\'action "$action": $e');
    }
  }

  void _voirDetailsSortie(SortieStockcom2 sortie) {
    print(
        '👁️ Navigation vers détails sortie Com2 tablette ${sortie.codeSortie}');

    try {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => VoirSortiesTabletCom2(
            sortie: sortie,
            onScreenOpen: () {
              print('📱 Écran détails sortie Com2 tablette ouvert');
            },
            onScreenClose: () {
              print('📱 Écran détails sortie Com2 tablette fermé');
            },
          ),
        ),
      );

      print('✅ Navigation vers détails Com2 tablette réussie');
    } catch (e) {
      print('❌ Erreur _voirDetailsSortie Com2: $e');
      _afficherMessageErreur('Impossible d\'afficher les détails: $e');
    }
  }

  // Imprimer une sortie Com2
  void _imprimerSortie(SortieStockcom2 sortie) {
    print('🖨️ Impression sortie Com2 ${sortie.codeSortie}');

    try {
      if (sortie.produits.isEmpty) {
        _afficherMessageErreur(
            'Cette sortie ne contient aucun produit à imprimer');
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                ),
              ),
              SizedBox(width: 8),
              Text('Préparation de l\'impression...'),
            ],
          ),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.blue,
        ),
      );

      print('✅ Navigation vers l\'impression Com2');

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImprimerPdfSortiescom2(
            sortie: sortie,
            title: 'Impression de la sortie ${sortie.codeSortie}',
            logoPath: 'assets/images/ilhami.png',
          ),
        ),
      ).then((result) {
        print('🔙 Retour de l\'impression Com2');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Impression de la sortie ${sortie.codeSortie} terminée'),
            backgroundColor: Colors.green,
          ),
        );
      }).catchError((error) {
        print('❌ Erreur navigation impression Com2: $error');
        _afficherMessageErreur('Erreur lors de l\'impression: $error');
      });
    } catch (e) {
      print('❌ Erreur _imprimerSortie Com2: $e');
      _afficherMessageErreur(
          'Erreur lors de l\'ouverture de l\'impression: $e');
    }
  }

  // Annuler une sortie Com2
  void _annulerSortie(SortieStockcom2 sortie) {
    print('❌ Annulation sortie Com2 ${sortie.codeSortie}');

    try {
      if (!sortie.isValide) {
        _afficherMessageErreur('❌ Cette sortie est déjà annulée');
        return;
      }

      if (sortie.idMagasin != widget.magasinId) {
        _afficherMessageErreur('❌ Cette sortie appartient à un autre magasin');
        return;
      }

      final nomUtilisateur = widget.userData['displayName'] ??
          widget.userData['nom'] ??
          widget.userData['name'] ??
          'Utilisateur';

      print('✅ Ouverture du dialog d\'annulation Com2');
      print('   Utilisateur: $nomUtilisateur');

      AlertAnnulationSortiecom2.show(
        context: context,
        sortie: sortie,
        nomUtilisateur: nomUtilisateur,
      ).then((result) async {
        print('🔙 Retour dialog annulation Com2: $result');

        if (result != null && result['confirmed'] == true) {
          await _traiterAnnulationSortie(sortie, result);
        } else {
          print('ℹ️ Annulation non confirmée');
        }
      }).catchError((error) {
        print('❌ Erreur dialog annulation Com2: $error');
        _afficherMessageErreur('Erreur lors de l\'ouverture du dialog: $error');
      });
    } catch (e) {
      print('❌ Erreur _annulerSortie Com2: $e');
      _afficherMessageErreur('Erreur lors de l\'annulation: $e');
    }
  }

  Future<void> _traiterAnnulationSortie(
      SortieStockcom2 sortie, Map<String, dynamic> result) async {
    print('⚙️ Traitement annulation Com2 pour ${sortie.codeSortie}');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            content: Container(
              padding: EdgeInsets.all(20),
              child: Row(
                children: [
                  SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      valueColor:
                          AlwaysStoppedAnimation<Color>(AppColors.orange),
                    ),
                  ),
                  SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Annulation en cours...',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Sortie: ${sortie.codeSortie}',
                          style:
                              TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                        Text(
                          'Magasin: ${sortie.nomMagasin}',
                          style:
                              TextStyle(fontSize: 14, color: Colors.grey[600]),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );

    try {
      print('🔄 Appel service annulation Com2...');

      final resultAnnulation = await _serviceSortie.annulerSortieMagasin(
        idSortie: sortie.idSortie,
        motifAnnulation: result['motifAnnulation'],
        annulePar: result['annulePar'],
        idMagasin: sortie.idMagasin,
      );

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      print('📊 Résultat Com2: $resultAnnulation');

      if (!mounted) return;

      if (resultAnnulation['success']) {
        print('✅ Annulation Com2 réussie');

        await _chargerSorties();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.check_circle, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sortie ${sortie.codeSortie} annulée avec succès pour ${resultAnnulation['magasin'] ?? sortie.nomMagasin}',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: Duration(seconds: 5),
            ),
          );
        }
      } else {
        print('❌ Échec annulation Com2: ${resultAnnulation['message']}');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  Icon(Icons.error, color: Colors.white, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child:
                        Text(resultAnnulation['message'] ?? 'Erreur inconnue'),
                  ),
                ],
              ),
              backgroundColor: Colors.red,
              duration: Duration(seconds: 6),
            ),
          );
        }
      }
    } catch (e, stack) {
      print('❌ Exception annulation Com2: $e');
      print('📚 Stack: $stack');

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(Icons.error, color: Colors.white, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                      'Erreur lors de l\'annulation pour ${sortie.nomMagasin}: $e'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: Duration(seconds: 6),
          ),
        );
      }
    }
  }

  void _afficherMessageErreur(String message) {
    print('⚠️ Message erreur Com2: $message');

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.error_outline, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Expanded(
                child: Text(message),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          duration: Duration(seconds: 5),
          action: SnackBarAction(
            label: 'OK',
            textColor: Colors.white,
            onPressed: () {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
            },
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey.shade100, Colors.white],
          ),
        ),
        child: Column(
          children: [
            // ===== LISTE DES SORTIES COM2 =====
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.grey.shade200, width: 1.5),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.06),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: _errorMessage.isNotEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.error_outline,
                                  size: 64,
                                  color: Colors.red[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _errorMessage,
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.red[600],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                const SizedBox(height: 16),
                                ElevatedButton(
                                  onPressed: _chargerSorties,
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.orange,
                                  ),
                                  child: const Text(
                                    'Réessayer',
                                    style: TextStyle(color: Colors.white),
                                  ),
                                ),
                              ],
                            ),
                          )
                        : SortiesListWidgetcom2(
                            isLoading: _isLoading,
                            searchController: _rechercheController,
                            localSorties: _sortiesAffichees,
                            selectedFilter: _selectedFilter,
                            searchQuery: _searchQuery,
                            onSearchChanged: _onSearchChanged,
                            onFilterChanged: _onFilterChanged,
                            onRefresh: _onRefresh,
                            getFilteredSorties: _getFilteredSorties,
                            onSortieTap: _onSortieTap,
                            onMenuAction: _onMenuAction,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
