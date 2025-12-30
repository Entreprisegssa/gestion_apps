import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';

import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/gestion_sorties.dart';
import 'package:gestion_apps/yedie/model%20yedie/panier_modifier_sorties_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/liste%20sorties%20yedie%20ordi/annuler_sorties_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/liste%20sorties%20yedie%20ordi/imprimer_sorties.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/liste%20sorties%20yedie%20ordi/liste_sorties_yedie.dart';
import 'package:gestion_apps/yedie/responsive/yedie%20ordi/liste%20sorties%20yedie%20ordi/voir_sorties_ordi.dart';

class GestionSortiesYedieOrdi extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;
  final String? entrepriseId; // 🆕 NOUVEAU: Ajouter l'ID de l'entreprise

  const GestionSortiesYedieOrdi({
    Key? key,
    required this.userData,
    required this.magasinId,
    this.entrepriseId, // 🆕 NOUVEAU: Ajouter l'ID de l'entreprise (optionnel pour compatibilité)
  }) : super(key: key);

  @override
  State<GestionSortiesYedieOrdi> createState() =>
      _GestionSortiesYedieOrdiState();
}

class _GestionSortiesYedieOrdiState extends State<GestionSortiesYedieOrdi> {
  final ServiceSortieProduitsYedie _serviceSortie =
      ServiceSortieProduitsYedie();

  List<SortieStockYedie> _sortiesAffichees = [];
  bool _isLoading = true;
  String _errorMessage = '';

  // Contrôleur pour le champ de recherche
  final TextEditingController _rechercheController = TextEditingController();

  // Sortie sélectionnée
  SortieStockYedie? _sortieSelectionnee;

  // Dates pour le filtre de période
  DateTime? _dateDebut;
  DateTime? _dateFin;

  // Variables de filtrage
  String _selectedFilter = 'Toutes';
  String _searchQuery = '';

  // Cache des logos d'entreprises
  Map<String, String> _entrepriseLogos = {};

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
  } // Charger les sorties pour l'entreprise

  void _initializeUserData() {
    _userData = widget.userData;
    _magasinId = widget.magasinId; // ✅ ASSIGNATION IMMÉDIATE

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('🏪 Ajustement initialisé pour magasin ID: $_magasinId');

    // ✅ CHARGEMENT ASYNCHRONE DU NOM EN ARRIÈRE-PLAN
    _loadMagasinName();
  }

  // 🔧 CORRECTION 1: Ajouter une méthode pour déboguer les actions
  void _debugAction(String action, SortieStockYedie sortie) {
    print('🐛 Action déclenchée: $action pour sortie ${sortie.codeSortie}');
    print('🐛 Sortie entreprise ID: ${sortie.idEntreprise}');
    print('🐛 Sortie magasin ID: ${sortie.idMagasin}');
    print('🐛 Widget magasin ID: ${widget.magasinId}');
    print('🐛 Sortie valide: ${sortie.isValide}');
  }

// 2. NOUVELLE MÉTHODE SÉPARÉE pour charger le nom du magasin
  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {}); // Rafraîchir l'UI avec le nom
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
      print('🔄 Début chargement sorties pour magasin: ${widget.magasinId}');

      // 🔧 CORRECTION: Appel plus robuste avec gestion d'erreur
      List<SortieStockYedie> sorties = [];

      try {
        // Essayer d'abord avec l'entreprise spécifique si disponible
        if (widget.entrepriseId != null && widget.entrepriseId!.isNotEmpty) {
          print(
              '🏢 Chargement avec entreprise spécifique: ${widget.entrepriseId}');
          sorties = await _serviceSortie.getHistoriqueSortiesByMagasin(
            idEntreprise: widget.entrepriseId!,
            idMagasin: widget.magasinId,
            dateDebut: _dateDebut,
            dateFin: _dateFin,
            limit: 100,
          );
        } else {
          print('🌐 Chargement global (toutes entreprises)');
          // Recherche globale si pas d'entreprise spécifique
          sorties = await _serviceSortie.getHistoriqueSortiesByMagasin(
            idEntreprise: '', // Vide = recherche globale
            idMagasin: widget.magasinId,
            dateDebut: _dateDebut,
            dateFin: _dateFin,
            limit: 100,
          );
        }
      } catch (e) {
        print('⚠️ Erreur chargement spécifique, tentative globale: $e');
        // Fallback: recherche globale
        sorties = await _serviceSortie.getHistoriqueSortiesByMagasin(
          idEntreprise: '',
          idMagasin: widget.magasinId,
          dateDebut: _dateDebut,
          dateFin: _dateFin,
          limit: 100,
        );
      }

      if (mounted) {
        setState(() {
          _sortiesAffichees = sorties;
          _isLoading = false;
        });

        print(
            '🏪 ${sorties.length} sortie(s) chargée(s) pour le magasin ${widget.magasinId}');

        // Debug: afficher les détails des sorties
        if (sorties.isNotEmpty) {
          print(
              '📋 Première sortie: ${sorties.first.codeSortie} - ${sorties.first.nomEntreprise}');
        } else {
          print('📋 Aucune sortie trouvée pour le magasin ${widget.magasinId}');
        }
      }
    } catch (e) {
      print('❌ Erreur chargement sorties magasin ${widget.magasinId}: $e');
      if (mounted) {
        setState(() {
          _errorMessage =
              'Erreur lors du chargement des sorties: ${e.toString()}';
          _isLoading = false;
          _sortiesAffichees =
              []; // S'assurer que la liste est vide en cas d'erreur
        });
      }
    }
  }

  // 🔄 CORRECTION: Modifier une sortie avec les bons paramètres

  // Filtrer les sorties selon les critères
  List<SortieStockYedie> _getFilteredSorties() {
    List<SortieStockYedie> filteredSorties = List.from(_sortiesAffichees);

    // Filtre par recherche textuelle
    if (_searchQuery.isNotEmpty) {
      final query = _searchQuery.toLowerCase();
      filteredSorties = filteredSorties.where((sortie) {
        return sortie.codeSortie.toLowerCase().contains(query) ||
            sortie.nomEntreprise.toLowerCase().contains(query) ||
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
        default:
          // Si c'est le nom d'une entreprise
          filteredSorties = filteredSorties
              .where((s) => s.nomEntreprise == _selectedFilter)
              .toList();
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

  // Sélectionner une sortie
  void _onSortieTap(SortieStockYedie sortie) {
    setState(() {
      _sortieSelectionnee = sortie;
    });
  } // Gérer les actions du menu contextuel

  void _onMenuAction(String action, SortieStockYedie sortie) {
    print('🎯 Action reçue: "$action" pour sortie ${sortie.codeSortie}');
    print('🔍 Entreprise: ${sortie.nomEntreprise}');
    print('🏪 Magasin: ${sortie.nomMagasin} (${sortie.idMagasin})');
    print('✅ Sortie valide: ${sortie.isValide}');

    try {
      switch (action) {
        case 'details':
          print('👁️ ACTION: Affichage des détails');
          _voirDetailsSortie(sortie);
          break;

        case 'imprimer':
          print('🖨️ ACTION: Impression PDF');
          _imprimerSortie(sortie);
          break;

        case 'modifier':
          print('✏️ ACTION: Modification de la sortie');
          _modifierSortie(sortie);
          break;

        case 'annuler':
          print('❌ ACTION: Annulation de la sortie');
          _annulerSortie(sortie);
          break;

        default:
          print('⚠️ Action inconnue: "$action"');
          print('📋 Actions disponibles: details, imprimer, modifier, annuler');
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

  void _voirDetailsSortie(SortieStockYedie sortie) {
    print('👁️ Affichage détails sortie ${sortie.codeSortie}');

    try {
      setState(() {
        _sortieSelectionnee = sortie;
      });

      // Feedback visuel
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.visibility, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Text('Affichage des détails de la sortie ${sortie.codeSortie}'),
            ],
          ),
          duration: Duration(seconds: 2),
          backgroundColor: AppColors.orange,
        ),
      );

      print('✅ Détails affichés avec succès');
    } catch (e) {
      print('❌ Erreur _voirDetailsSortie: $e');
      _afficherMessageErreur('Impossible d\'afficher les détails: $e');
    }
  }

  // Modifier une sortie
  void _modifierSortie(SortieStockYedie sortie) {
    print('✏️ Modification sortie ${sortie.codeSortie}');

    try {
      // Vérifications étendues
      if (!sortie.isValide) {
        _afficherMessageErreur('❌ Impossible de modifier une sortie annulée');
        return;
      }

      if (sortie.idMagasin != widget.magasinId) {
        _afficherMessageErreur('❌ Cette sortie appartient à un autre magasin');
        print('   Magasin sortie: ${sortie.idMagasin}');
        print('   Magasin widget: ${widget.magasinId}');
        return;
      }

      if (sortie.idEntreprise.isEmpty) {
        _afficherMessageErreur('❌ ID entreprise manquant pour cette sortie');
        return;
      }

      print('✅ Toutes les vérifications passées');
      print('   Entreprise: ${sortie.idEntreprise}');
      print('   Magasin: ${sortie.idMagasin}');

      // Feedback de préparation
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(Icons.edit, color: Colors.white, size: 16),
              SizedBox(width: 8),
              Text('Ouverture de l\'éditeur pour ${sortie.codeSortie}...'),
            ],
          ),
          duration: Duration(seconds: 1),
          backgroundColor: AppColors.orange,
        ),
      );

      showDialog(
        context: context,
        barrierColor: Colors.black54,
        barrierDismissible: false,
        builder: (context) => Stack(
          children: [
            // Zone de fermeture (optionnelle)
            Positioned.fill(
              child: GestureDetector(
                onTap: () {
                  print('🔘 Fermeture par tap extérieur');
                  Navigator.pop(context);
                },
                child: Container(color: Colors.transparent),
              ),
            ),

            // Panneau de modification
            PanierModifierSortiesYedie(
              sortie: sortie,
              width: MediaQuery.of(context).size.width * 0.3,
              userData: widget.userData,
              entrepriseId: sortie.idEntreprise,
              onSortieModified: (sortieModifiee) async {
                print('✅ Sortie ${sortie.codeSortie} modifiée avec succès');
                Navigator.pop(context);

                try {
                  // Recharger les données
                  await _chargerSorties();

                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Row(
                          children: [
                            Icon(Icons.check_circle,
                                color: Colors.white, size: 16),
                            SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Sortie ${sortie.codeSortie} modifiée avec succès pour ${sortie.nomMagasin}',
                              ),
                            ),
                          ],
                        ),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 4),
                      ),
                    );

                    // Mettre à jour la sélection
                    if (_sortieSelectionnee?.idSortie == sortie.idSortie) {
                      setState(() {
                        _sortieSelectionnee =
                            sortieModifiee as SortieStockYedie?;
                      });
                    }
                  }
                } catch (e) {
                  print('❌ Erreur rechargement après modification: $e');
                  if (mounted) {
                    _afficherMessageErreur(
                        'Modification réussie mais erreur de rafraîchissement: $e');
                  }
                }
              },
              onClose: () {
                print('🔘 Fermeture du panneau de modification');
                Navigator.pop(context);
              },
            ),
          ],
        ),
      );
    } catch (e) {
      print('❌ Erreur _modifierSortie: $e');
      _afficherMessageErreur('Erreur lors de l\'ouverture de l\'éditeur: $e');
    }
  }

  // Imprimer une sortie
  void _imprimerSortie(SortieStockYedie sortie) {
    print('🖨️ Impression sortie ${sortie.codeSortie}');

    try {
      // Vérifications préalables
      if (sortie.produits.isEmpty) {
        _afficherMessageErreur(
            'Cette sortie ne contient aucun produit à imprimer');
        return;
      }

      // Feedback immédiat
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

      print('✅ Navigation vers l\'impression');

      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImprimerPdfSortiesYedie(
            sortie: sortie,
            title: 'Impression de la sortie ${sortie.codeSortie}',
            logoPath: 'assets/images/ilhami.png',
          ),
        ),
      ).then((result) {
        print('🔙 Retour de l\'impression');

        // Message de succès au retour
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content:
                Text('Impression de la sortie ${sortie.codeSortie} terminée'),
            backgroundColor: Colors.green,
          ),
        );
      }).catchError((error) {
        print('❌ Erreur navigation impression: $error');
        _afficherMessageErreur('Erreur lors de l\'impression: $error');
      });
    } catch (e) {
      print('❌ Erreur _imprimerSortie: $e');
      _afficherMessageErreur(
          'Erreur lors de l\'ouverture de l\'impression: $e');
    }
  }
  // Annuler une sortie

  void _annulerSortie(SortieStockYedie sortie) {
    print('❌ Annulation sortie ${sortie.codeSortie}');

    try {
      // Vérifications
      if (!sortie.isValide) {
        _afficherMessageErreur('❌ Cette sortie est déjà annulée');
        return;
      }

      if (sortie.idMagasin != widget.magasinId) {
        _afficherMessageErreur('❌ Cette sortie appartient à un autre magasin');
        return;
      }

      // Préparer les données utilisateur
      final nomUtilisateur = widget.userData['displayName'] ??
          widget.userData['nom'] ??
          widget.userData['name'] ??
          'Utilisateur';

      print('✅ Ouverture du dialog d\'annulation');
      print('   Utilisateur: $nomUtilisateur');

      AlertAnnulationSortie.show(
        context: context,
        sortie: sortie,
        nomUtilisateur: nomUtilisateur,
      ).then((result) async {
        print('🔙 Retour dialog annulation: $result');

        if (result != null && result['confirmed'] == true) {
          await _traiterAnnulationSortie(sortie, result);
        } else {
          print('ℹ️ Annulation non confirmée');
        }
      }).catchError((error) {
        print('❌ Erreur dialog annulation: $error');
        _afficherMessageErreur('Erreur lors de l\'ouverture du dialog: $error');
      });
    } catch (e) {
      print('❌ Erreur _annulerSortie: $e');
      _afficherMessageErreur('Erreur lors de l\'annulation: $e');
    }
  }

  Future<void> _traiterAnnulationSortie(
      SortieStockYedie sortie, Map<String, dynamic> result) async {
    print('⚙️ Traitement annulation pour ${sortie.codeSortie}');

    // Dialog de chargement avec style amélioré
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
      print('🔄 Appel service annulation...');

      final resultAnnulation = await _serviceSortie.annulerSortieMagasin(
        idEntreprise: sortie.idEntreprise,
        idSortie: sortie.idSortie,
        motifAnnulation: result['motifAnnulation'],
        annulePar: result['annulePar'],
      );

      // Fermer le dialog de chargement
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop();
      }

      print('📊 Résultat: $resultAnnulation');

      if (!mounted) return;

      if (resultAnnulation['success']) {
        print('✅ Annulation réussie');

        // Recharger les données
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

          // Désélectionner si nécessaire
          if (_sortieSelectionnee?.idSortie == sortie.idSortie) {
            setState(() {
              _sortieSelectionnee = null;
            });
          }
        }
      } else {
        print('❌ Échec annulation: ${resultAnnulation['message']}');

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
      print('❌ Exception annulation: $e');
      print('📚 Stack: $stack');

      // Fermer le dialog de chargement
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
                    'Erreur lors de l\'annulation pour ${sortie.nomMagasin}: $e',
                  ),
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

  // 🔧 CORRECTION 8: Améliorer _afficherMessageErreur avec plus d'infos
  void _afficherMessageErreur(String message) {
    print('⚠️ Message erreur: $message');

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

  // 🔧 CORRECTION 9: Ajouter une méthode de test pour les actions
  void _testerActions() {
    print('🧪 Test des actions disponibles');

    if (_sortiesAffichees.isNotEmpty) {
      final sortieTest = _sortiesAffichees.first;
      print('🧪 Test avec sortie: ${sortieTest.codeSortie}');

      // Tester chaque action
      print('🧪 Test action VOIR...');
      _onMenuAction('view', sortieTest);

      Future.delayed(const Duration(seconds: 1), () {
        print('🧪 Test action IMPRIMER...');
        _onMenuAction('print', sortieTest);
      });
    } else {
      print('🧪 Aucune sortie disponible pour le test');
    }
  }

  // 🔧 CORRECTION 10: Améliorer le build avec bouton de test (temporaire)
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Partie gauche - Liste des sorties
          Expanded(
            flex: 2,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border(
                  right: BorderSide(color: Colors.grey.shade300, width: 1),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // En-tête avec bouton de test (TEMPORAIRE)

                  // _buildEntreprisesInfo(),

                  // Liste des sorties
                  Expanded(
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
                        : SortiesListWidgetYedie(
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
                            onMenuAction: _onMenuAction, // 🔧 Callback corrigé
                            entrepriseLogos: _entrepriseLogos,
                          ),
                  ),
                ],
              ),
            ),
          ),

          // Partie droite - Détails de la sortie
          Expanded(
            flex: 3,
            child: _sortieSelectionnee == null
                ? Container(
                    color: Colors.grey[50],
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.outbox_outlined,
                            size: 64,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Sélectionnez une sortie pour voir les détails',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Magasin: ${_nomMagasin}',
                            style: TextStyle(
                              color: Colors.grey[500],
                              fontSize: 14,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  )
                : VoirSortiesOrdi(sortie: _sortieSelectionnee!),
          ),
        ],
      ),
    );
  }
}
