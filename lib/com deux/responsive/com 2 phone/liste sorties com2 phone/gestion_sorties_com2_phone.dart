import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20deux/firebasedata%20com%202/gestion_sorties.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/liste%20sorties%20com2%20ordi/annuler_sorties_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/liste%20sorties%20com2%20ordi/imprimer_sorties.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20ordi/liste%20sorties%20com2%20ordi/liste_sorties_com2.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20phone/liste%20sorties%20com2%20phone/annuler_sorties_com2_phone.dart';
import 'package:gestion_apps/com%20deux/responsive/com%202%20phone/liste%20sorties%20com2%20phone/voir_sorties_phone.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionSortiesCom2Phone extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;

  const GestionSortiesCom2Phone({
    super.key,
    required this.userData,
    required this.magasinId,
  });

  @override
  State<GestionSortiesCom2Phone> createState() =>
      _GestionSortiesCom2PhoneState();
}

class _GestionSortiesCom2PhoneState extends State<GestionSortiesCom2Phone> {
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

  // Variables spécifiques au téléphone
  bool _isSearchExpanded = false;
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();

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
        '📱 Gestion sorties Com2 mobile initialisée pour magasin ID: $_magasinId');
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
          '🔄 Début chargement sorties Com2 mobile pour magasin: ${widget.magasinId}');

      List<SortieStockcom2> sorties = [];

      try {
        print(
            '📱 Chargement sorties Com2 mobile pour magasin: ${widget.magasinId}');
        sorties = await _serviceSortie.getHistoriqueSortiesByMagasin(
          idMagasin: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
          limit: 50, // Limite réduite pour mobile
        );
      } catch (e) {
        print('⚠️ Erreur chargement sorties Com2 mobile: $e');
        throw e;
      }

      if (mounted) {
        setState(() {
          _sortiesAffichees = sorties;
          _isLoading = false;
        });

        print(
            '📱 ${sorties.length} sortie(s) Com2 mobile chargée(s) pour le magasin ${widget.magasinId}');

        if (sorties.isNotEmpty) {
          print('📋 Première sortie: ${sorties.first.codeSortie}');
        } else {
          print(
              '📋 Aucune sortie Com2 mobile trouvée pour le magasin ${widget.magasinId}');
        }
      }
    } catch (e) {
      print(
          '❌ Erreur chargement sorties Com2 mobile magasin ${widget.magasinId}: $e');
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

  // Basculer l'expansion de la recherche
  void _toggleSearchExpansion() {
    setState(() {
      _isSearchExpanded = !_isSearchExpanded;
      if (!_isSearchExpanded) {
        _rechercheController.clear();
        _searchQuery = '';
      }
    });
  }

  // Rafraîchir la liste
  void _onRefresh() {
    _chargerSorties();
  }

  // Sélectionner une sortie pour navigation mobile
  void _onSortieTap(SortieStockcom2 sortie) {
    print(
        '📱 Navigation vers détails sortie Com2 mobile: ${sortie.codeSortie}');

    Navigator.of(context).push(
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) =>
            VoirSortiesPhoneCom2(
          sortie: sortie,
          onScreenOpen: () {
            print('📱 Écran détails sortie Com2 mobile ouvert');
          },
          onScreenClose: () {
            print('📱 Écran détails sortie Com2 mobile fermé');
          },
        ),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          const begin = Offset(1.0, 0.0);
          const end = Offset.zero;
          const curve = Curves.easeInOut;

          var tween = Tween(begin: begin, end: end).chain(
            CurveTween(curve: curve),
          );

          return SlideTransition(
            position: animation.drive(tween),
            child: child,
          );
        },
        transitionDuration: const Duration(milliseconds: 300),
      ),
    );
  }

  // Afficher le bottom sheet des filtres
  void _showFilterBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Handle
            Container(
              margin: const EdgeInsets.only(top: 12),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),

            // Header
            Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  Icon(Icons.filter_list, color: AppColors.orange, size: 24),
                  const SizedBox(width: 12),
                  const Text(
                    'Filtrer les sorties',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: () {
                      setState(() {
                        _selectedFilter = 'Toutes';
                      });
                      Navigator.pop(context);
                    },
                    child: const Text('Réinitialiser'),
                  ),
                ],
              ),
            ),

            // Options de filtre
            ...[
              'Toutes',
              'Valides',
              'Annulées',
              'Aujourd\'hui',
              'Cette semaine',
              'Ce mois',
              'Grosses sorties (>100)',
              'Moyennes sorties (10-100)',
              'Petites sorties (<10)'
            ].map((filter) => ListTile(
                  leading: Radio<String>(
                    value: filter,
                    groupValue: _selectedFilter,
                    onChanged: (value) {
                      setState(() {
                        _selectedFilter = value ?? 'Toutes';
                      });
                      Navigator.pop(context);
                    },
                    activeColor: AppColors.orange,
                  ),
                  title: Text(filter),
                  onTap: () {
                    setState(() {
                      _selectedFilter = filter;
                    });
                    Navigator.pop(context);
                  },
                )),

            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  // Gérer les actions du menu contextuel
  void _onMenuAction(String action, SortieStockcom2 sortie) {
    print(
        '🎯 Action reçue: "$action" pour sortie Com2 mobile ${sortie.codeSortie}');
    print('🏪 Magasin: ${sortie.nomMagasin} (${sortie.idMagasin})');
    print('✅ Sortie valide: ${sortie.isValide}');

    try {
      switch (action) {
        case 'details':
          print('👁️ ACTION: Affichage des détails mobile Com2');
          _voirDetailsSortie(sortie);
          break;

        case 'imprimer':
          print('🖨️ ACTION: Impression PDF Com2 mobile');
          _imprimerSortie(sortie);
          break;

        case 'annuler':
          print('❌ ACTION: Annulation de la sortie Com2 mobile');
          _annulerSortie(sortie);
          break;

        default:
          print('⚠️ Action inconnue: "$action"');
          _afficherMessageErreur('Action "$action" non reconnue');
          return;
      }

      print('✅ Action "$action" exécutée avec succès');
    } catch (e, stack) {
      print('❌ ERREUR dans _onMenuAction mobile:');
      print('   Action: $action');
      print('   Sortie: ${sortie.codeSortie}');
      print('   Erreur: $e');
      print('   Stack: $stack');

      _afficherMessageErreur('Erreur lors de l\'action "$action": $e');
    }
  }

  void _voirDetailsSortie(SortieStockcom2 sortie) {
    print(
        '👁️ Navigation vers détails sortie Com2 mobile ${sortie.codeSortie}');
    _onSortieTap(sortie);
  }

  // Imprimer une sortie Com2 mobile
  void _imprimerSortie(SortieStockcom2 sortie) {
    print('🖨️ Impression sortie Com2 mobile ${sortie.codeSortie}');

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
              const SizedBox(width: 8),
              const Text('Préparation de l\'impression...'),
            ],
          ),
          duration: const Duration(seconds: 2),
          backgroundColor: Colors.blue,
        ),
      );

      print('✅ Navigation vers l\'impression Com2 mobile');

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
        print('🔙 Retour de l\'impression Com2 mobile');

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Impression de la sortie ${sortie.codeSortie} terminée'),
            backgroundColor: Colors.green,
          ),
        );
      }).catchError((error) {
        print('❌ Erreur navigation impression Com2 mobile: $error');
        _afficherMessageErreur('Erreur lors de l\'impression: $error');
      });
    } catch (e) {
      print('❌ Erreur _imprimerSortie Com2 mobile: $e');
      _afficherMessageErreur(
          'Erreur lors de l\'ouverture de l\'impression: $e');
    }
  }

  // Annuler une sortie Com2 mobile
  void _annulerSortie(SortieStockcom2 sortie) {
    print('❌ Annulation sortie Com2 mobile ${sortie.codeSortie}');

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

      print('✅ Ouverture du dialog d\'annulation Com2 mobile');
      print('   Utilisateur: $nomUtilisateur');

      AnnulerSortiesCom2Phone.show(
        context: context,
        sortie: sortie,
        nomUtilisateur: nomUtilisateur,
      ).then((result) async {
        print('🔙 Retour dialog annulation Com2 mobile: $result');

        if (result != null && result['confirmed'] == true) {
          await _traiterAnnulationSortie(sortie, result);
        } else {
          print('ℹ️ Annulation non confirmée');
        }
      }).catchError((error) {
        print('❌ Erreur dialog annulation Com2 mobile: $error');
        _afficherMessageErreur('Erreur lors de l\'ouverture du dialog: $error');
      });
    } catch (e) {
      print('❌ Erreur _annulerSortie Com2 mobile: $e');
      _afficherMessageErreur('Erreur lors de l\'annulation: $e');
    }
  }

  Future<void> _traiterAnnulationSortie(
      SortieStockcom2 sortie, Map<String, dynamic> result) async {
    print('⚙️ Traitement annulation Com2 mobile pour ${sortie.codeSortie}');

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return WillPopScope(
          onWillPop: () async => false,
          child: AlertDialog(
            content: Container(
              padding: const EdgeInsets.all(20),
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
                  const SizedBox(width: 20),
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Annulation en cours...',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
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
      print('🔄 Appel service annulation Com2 mobile...');

      final resultAnnulation = await _serviceSortie.annulerSortieMagasin(
        idSortie: sortie.idSortie,
        motifAnnulation: result['motifAnnulation'],
        annulePar: result['annulePar'],
        idMagasin: sortie.idMagasin,
      );

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      print('📊 Résultat Com2 mobile: $resultAnnulation');

      if (!mounted) return;

      if (resultAnnulation['success']) {
        print('✅ Annulation Com2 mobile réussie');

        await _chargerSorties();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sortie ${sortie.codeSortie} annulée avec succès pour ${resultAnnulation['magasin'] ?? sortie.nomMagasin}',
                    ),
                  ),
                ],
              ),
              backgroundColor: Colors.green,
              duration: const Duration(seconds: 5),
            ),
          );
        }
      } else {
        print('❌ Échec annulation Com2 mobile: ${resultAnnulation['message']}');

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(
                children: [
                  const Icon(Icons.error, color: Colors.white, size: 16),
                  const SizedBox(width: 8),
                  Expanded(
                    child:
                        Text(resultAnnulation['message'] ?? 'Erreur inconnue'),
                  ),
                ],
              ),
              backgroundColor: Colors.red,
              duration: const Duration(seconds: 6),
            ),
          );
        }
      }
    } catch (e, stack) {
      print('❌ Exception annulation Com2 mobile: $e');
      print('📚 Stack: $stack');

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.error, color: Colors.white, size: 16),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                      'Erreur lors de l\'annulation pour ${sortie.nomMagasin}: $e'),
                ),
              ],
            ),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 6),
          ),
        );
      }
    }
  }

  void _afficherMessageErreur(String message) {
    print('⚠️ Message erreur Com2 mobile: $message');

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 16),
              const SizedBox(width: 8),
              Expanded(
                child: Text(message),
              ),
            ],
          ),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 5),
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
      key: _scaffoldKey,
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sorties Com2',
              style: TextStyle(
                color: Colors.black87,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            if (_nomMagasin != null)
              Text(
                _nomMagasin!,
                style: TextStyle(
                  color: Colors.grey[600],
                  fontSize: 12,
                ),
              ),
          ],
        ),
        actions: [
          // Bouton de recherche
          IconButton(
            icon: Icon(
              _isSearchExpanded ? Icons.search_off : Icons.search,
              color: AppColors.orange,
            ),
            onPressed: _toggleSearchExpansion,
          ),

          // Bouton de filtre
          IconButton(
            icon: Stack(
              children: [
                Icon(Icons.filter_list, color: AppColors.orange),
                if (_selectedFilter != 'Toutes')
                  Positioned(
                    right: 0,
                    top: 0,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        color: Colors.red,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
              ],
            ),
            onPressed: _showFilterBottomSheet,
          ),

          // Bouton de rafraîchissement
          IconButton(
            icon: Icon(Icons.refresh, color: AppColors.orange),
            onPressed: _onRefresh,
          ),
        ],
        bottom: _isSearchExpanded
            ? PreferredSize(
                preferredSize: const Size.fromHeight(60),
                child: Container(
                  padding: const EdgeInsets.all(12),
                  color: Colors.white,
                  child: TextField(
                    controller: _rechercheController,
                    onChanged: _onSearchChanged,
                    autofocus: true,
                    decoration: InputDecoration(
                      hintText: 'Rechercher une sortie...',
                      prefixIcon: Icon(Icons.search, color: AppColors.orange),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: const Icon(Icons.clear),
                              onPressed: () {
                                _rechercheController.clear();
                                _onSearchChanged('');
                              },
                            )
                          : null,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: Colors.grey.shade300),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide(color: AppColors.orange),
                      ),
                      filled: true,
                      fillColor: Colors.grey.shade50,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
              )
            : null,
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Colors.grey.shade50, Colors.white],
          ),
        ),
        child: RefreshIndicator(
          onRefresh: () async => _onRefresh(),
          color: AppColors.orange,
          child: _errorMessage.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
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
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(
                                horizontal: 24, vertical: 12),
                          ),
                          child: const Text(
                            'Réessayer',
                            style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : _isLoading
                  ? Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          CircularProgressIndicator(
                            valueColor:
                                AlwaysStoppedAnimation<Color>(AppColors.orange),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Chargement des sorties...',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    )
                  : _getFilteredSorties().isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  Icons.inbox_outlined,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  _searchQuery.isNotEmpty ||
                                          _selectedFilter != 'Toutes'
                                      ? 'Aucune sortie trouvée'
                                      : 'Aucune sortie disponible',
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.grey[600],
                                  ),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _searchQuery.isNotEmpty ||
                                          _selectedFilter != 'Toutes'
                                      ? 'Essayez de modifier vos critères de recherche'
                                      : 'Les sorties apparaîtront ici une fois créées',
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.grey[500],
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                                if (_searchQuery.isNotEmpty ||
                                    _selectedFilter != 'Toutes') ...[
                                  const SizedBox(height: 16),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      setState(() {
                                        _searchQuery = '';
                                        _selectedFilter = 'Toutes';
                                        _rechercheController.clear();
                                        _isSearchExpanded = false;
                                      });
                                    },
                                    icon: const Icon(Icons.clear_all, size: 18),
                                    label: const Text('Effacer les filtres'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.orange,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        )
                      : ListView.builder(
                          padding: const EdgeInsets.all(12),
                          itemCount: _getFilteredSorties().length,
                          itemBuilder: (context, index) {
                            final sortie = _getFilteredSorties()[index];
                            return _buildSortieCard(sortie);
                          },
                        ),
        ),
      ),
    );
  }

  Widget _buildSortieCard(SortieStockcom2 sortie) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: sortie.isValide ? Colors.grey.shade200 : Colors.red.shade200,
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => _onSortieTap(sortie),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header avec code et status
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sortie.codeSortie,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          if (sortie.destinataire != null &&
                              sortie.destinataire!.isNotEmpty)
                            Text(
                              'Dest: ${sortie.destinataire}',
                              style: TextStyle(
                                fontSize: 13,
                                color: Colors.grey[600],
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Status badge
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: sortie.isValide
                            ? Colors.green.withOpacity(0.1)
                            : Colors.red.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: sortie.isValide ? Colors.green : Colors.red,
                          width: 1,
                        ),
                      ),
                      child: Text(
                        sortie.isValide ? 'Valide' : 'Annulée',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: sortie.isValide ? Colors.green : Colors.red,
                        ),
                      ),
                    ),

                    // Menu contextuel
                    PopupMenuButton<String>(
                      onSelected: (action) => _onMenuAction(action, sortie),
                      icon: Icon(Icons.more_vert,
                          color: Colors.grey[600], size: 20),
                      itemBuilder: (BuildContext context) => [
                        const PopupMenuItem<String>(
                          value: 'details',
                          child: Row(
                            children: [
                              Icon(Icons.visibility,
                                  size: 18, color: Colors.blue),
                              SizedBox(width: 8),
                              Text('Voir détails'),
                            ],
                          ),
                        ),
                        const PopupMenuItem<String>(
                          value: 'imprimer',
                          child: Row(
                            children: [
                              Icon(Icons.print, size: 18, color: Colors.green),
                              SizedBox(width: 8),
                              Text('Imprimer'),
                            ],
                          ),
                        ),
                        if (sortie.isValide)
                          const PopupMenuItem<String>(
                            value: 'annuler',
                            child: Row(
                              children: [
                                Icon(Icons.cancel, size: 18, color: Colors.red),
                                SizedBox(width: 8),
                                Text('Annuler'),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                // Informations principales en format compact mobile
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow(
                            Icons.calendar_today,
                            'Date',
                            _formatDate(sortie.dateSortie.toDate()),
                          ),
                          const SizedBox(height: 6),
                          _buildInfoRow(
                            Icons.inventory_2,
                            'Quantité',
                            '${sortie.quantiteTotale}',
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildInfoRow(
                            Icons.category,
                            'Type',
                            sortie.typeSortie,
                          ),
                          const SizedBox(height: 6),
                          _buildInfoRow(
                            Icons.shopping_bag,
                            'Produits',
                            '${sortie.produits.length}',
                          ),
                        ],
                      ),
                    ),
                  ],
                ),

                // Montant si disponible
                if (sortie.montantTotal != null &&
                    sortie.montantTotal! > 0) ...[
                  const SizedBox(height: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.orange.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.attach_money,
                            size: 16, color: AppColors.orange),
                        const SizedBox(width: 4),
                        Text(
                          '${sortie.montantTotal!.toStringAsFixed(0)} FCFA',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                // Indicateur de navigation
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      'Tap pour plus de détails',
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.grey[500],
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Icon(
                      Icons.arrow_forward_ios,
                      size: 12,
                      color: Colors.grey[400],
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 14, color: Colors.grey[600]),
        const SizedBox(width: 6),
        Expanded(
          child: RichText(
            text: TextSpan(
              style: const TextStyle(fontSize: 12, color: Colors.black87),
              children: [
                TextSpan(
                  text: '$label: ',
                  style: TextStyle(
                    color: Colors.grey[600],
                    fontWeight: FontWeight.normal,
                  ),
                ),
                TextSpan(
                  text: value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final sortieDate = DateTime(date.year, date.month, date.day);

    if (sortieDate == today) {
      return 'Aujourd\'hui ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else if (sortieDate == today.subtract(const Duration(days: 1))) {
      return 'Hier ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    } else {
      return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year.toString().substring(2)} ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
    }
  }
}
