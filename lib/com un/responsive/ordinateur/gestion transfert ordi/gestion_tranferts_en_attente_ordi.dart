import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/services_transfert.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/annuler_tranfert_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/liste_transfert_en_attente.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/revoir_tranfert_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/valider_transfert_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/voir_details_tranfert_ordi.dart';

class GestionTranfertsEnAttenteOrdi extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;

  const GestionTranfertsEnAttenteOrdi(
      {super.key, required this.userData, required this.magasinId});

  @override
  State<GestionTranfertsEnAttenteOrdi> createState() =>
      _GestionTranfertsEnAttenteOrdiState();
}

class _GestionTranfertsEnAttenteOrdiState
    extends State<GestionTranfertsEnAttenteOrdi> {
  final ServiceTransfert _serviceTransfert = ServiceTransfert();

  bool _isLoading = true;
  List<TransfertData> _transferts = [];
  String _magasinNom = '';

  // ===== ÉTATS POUR LA PARTIE DROITE =====
  TransfertData? _transfertSelectionne;
  bool _showDetails = false;
  bool _showRevoir = false;
  Map<String, dynamic>? _transfertCompletSelectionne;

  @override
  void initState() {
    super.initState();
    _chargerDonneesMagasin();
    _chargerTransferts();
  }

  Future<void> _chargerDonneesMagasin() async {
    try {
      DocumentSnapshot magasinDoc = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .get();

      if (magasinDoc.exists) {
        final data = magasinDoc.data() as Map<String, dynamic>;
        setState(() {
          _magasinNom = data['nom'] ?? 'Magasin inconnu';
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des données magasin: $e');
    }
  }

  Future<void> _chargerTransferts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print("Chargement des transferts pour magasin: ${widget.magasinId}");

      Map<String, dynamic> resultat =
          await _serviceTransfert.getAllTransfertsComplets(widget.magasinId);

      if (resultat['success']) {
        List<Map<String, dynamic>> transfertsData = resultat['transferts'];
        print("Nombre de transferts reçus: ${transfertsData.length}");

        List<TransfertData> transferts = transfertsData.map((data) {
          return TransfertData(
            id: data['id'] ?? '',
            magasinSourceId: data['magasinSourceId'] ?? '',
            magasinSourceNom: data['magasinSourceNom'] ?? '',
            magasinDestinationId: data['magasinDestinationId'] ?? '',
            magasinDestinationNom: data['magasinDestinationNom'] ?? '',
            dateTransfert: _convertirTimestamp(data['dateTransfert']),
            nombreProduits: (data['produits'] as List?)?.length ?? 0,
            montantTotal: (data['totalTransfert'] ?? 0.0).toDouble(),
            status: data['status'] ?? 'unknown',
            utilisateurNom: data['utilisateurNom'] ?? 'Utilisateur inconnu',
            commentaire: data['commentaireValidation'] ?? data['commentaire'],
            typeAffichage: data['typeAffichage'] ?? 'inconnu',
            priorite: data['priorite'] ?? 999,
            badgeColor: data['badgeColor'] ?? 'grey',
            badgeText: data['badgeText'] ?? 'INCONNU',
          );
        }).toList();

        setState(() {
          _transferts = transferts;
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
        });
      }
    } catch (e, stackTrace) {
      print('Erreur lors du chargement des transferts: $e');
      print('Stack trace: $stackTrace');
      setState(() {
        _isLoading = false;
      });
    }
  }

  DateTime _convertirTimestamp(dynamic timestamp) {
    if (timestamp == null) return DateTime.now();
    if (timestamp is Timestamp) return timestamp.toDate();
    if (timestamp is DateTime) return timestamp;
    return DateTime.now();
  }

  // ===== 1. FONCTION VOIR DÉTAILS (PANNEAU DROITE) =====
  void _onVoirDetails(TransfertData transfert) async {
    if (!mounted) return;

    print('🔍 VOIR DÉTAILS - Transfert: ${transfert.id}');

    try {
      // Charger les détails directement depuis Firestore
      String collection;
      bool estEntrant = transfert.magasinDestinationId == widget.magasinId;

      if (transfert.status == 'pending') {
        collection = estEntrant
            ? 'transferts_en_attente_entrants'
            : 'transferts_en_attente_sortants';
      } else {
        collection = estEntrant ? 'transferts_recus' : 'transferts_realises';
      }

      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .collection(collection)
          .doc(transfert.id)
          .get();

      if (doc.exists) {
        Map<String, dynamic> donneesCompletes =
            doc.data() as Map<String, dynamic>;

        setState(() {
          _transfertSelectionne = transfert;
          _transfertCompletSelectionne = donneesCompletes;
          _showDetails = true;
          _showRevoir = false;
        });
      } else {
        print('Document non trouvé pour le transfert: ${transfert.id}');
        _showErrorSnackBar('Impossible de charger les détails du transfert');
      }
    } catch (e) {
      print('Erreur lors du chargement des détails: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors du chargement des détails');
      }
    }
  }

  // ===== 2. FONCTION REVOIR (PANNEAU DE DROITE À GAUCHE) =====
  void _onRevoir(TransfertData transfert) async {
    if (!mounted) return;

    print('🔄 REVOIR - Transfert: ${transfert.id}');

    try {
      print('📊 Chargement des détails pour révision...');

      // Charger les détails
      String collection;
      bool estEntrant = transfert.magasinDestinationId == widget.magasinId;

      if (transfert.status == 'pending') {
        collection = estEntrant
            ? 'transferts_en_attente_entrants'
            : 'transferts_en_attente_sortants';
      } else {
        collection = estEntrant ? 'transferts_recus' : 'transferts_realises';
      }

      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .collection(collection)
          .doc(transfert.id)
          .get();

      if (doc.exists) {
        Map<String, dynamic> donneesCompletes =
            doc.data() as Map<String, dynamic>;

        setState(() {
          _transfertSelectionne = transfert;
          _transfertCompletSelectionne = donneesCompletes;
          _showRevoir = true;
          _showDetails = false; // Désactiver la vue détails
        });
      } else {
        print('Document non trouvé pour le transfert: ${transfert.id}');
        _showErrorSnackBar('Impossible de charger les détails du transfert');
      }
    } catch (e) {
      print('💥 Erreur revoir: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors de l\'ouverture de la révision: $e');
      }
    }
  }

  // ===== 3. FONCTION VALIDER (ALERT DIALOG) =====
  void _onValider(TransfertData transfert) async {
    if (!mounted) return;

    print('✅ VALIDER - Transfert: ${transfert.id}');

    bool estEntrantEnAttente =
        transfert.magasinDestinationId == widget.magasinId &&
            transfert.status == 'pending';

    if (!estEntrantEnAttente) {
      print(
          '❌ Transfert non validable - Status: ${transfert.status}, Destination: ${transfert.magasinDestinationId}');
      _showErrorSnackBar('Ce transfert ne peut pas être validé');
      return;
    }

    try {
      print('📊 Chargement des détails pour validation...');

      // Charger les détails SANS activer la vue détails
      String collection = 'transferts_en_attente_entrants';

      DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .collection(collection)
          .doc(transfert.id)
          .get();

      if (doc.exists) {
        Map<String, dynamic> donneesCompletes =
            doc.data() as Map<String, dynamic>;

        // NE PAS mettre à jour les états de vue pour éviter l'activation automatique des détails
        print('✅ Ouverture dialog de validation...');

        // UTILISATION DE AlertValidationTransfert avec modifications possibles
        Map<String, dynamic>? resultatValidation =
            await AlertValidationTransfert.show(
          context: context,
          transfert: donneesCompletes,
          nomUtilisateur: widget.userData['nom'] ?? 'Utilisateur',
        );

        if (resultatValidation != null &&
            resultatValidation['confirmed'] == true) {
          await _traiterValidationTransfert(transfert, resultatValidation);
        }
      } else {
        print('❌ Données incomplètes pour validation');
        _showErrorSnackBar('Impossible de charger les données du transfert');
      }
    } catch (e) {
      print('💥 Erreur validation: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors de la validation: $e');
      }
    }
  }

  // ===== TRAITEMENT DE LA VALIDATION =====
  Future<void> _traiterValidationTransfert(
      TransfertData transfert, Map<String, dynamic> resultatValidation) async {
    if (!resultatValidation['confirmed']) return;

    try {
      setState(() => _isLoading = true);

      print('🔄 Validation du transfert avec résultat: $resultatValidation');

      Map<String, dynamic>? modifications =
          resultatValidation['modificationsQuantites'];
      String? commentaire = resultatValidation['commentaireValidation'];

      print('📋 Modifications: $modifications');
      print('💬 Commentaire: $commentaire');

      Map<String, dynamic> resultat =
          await _serviceTransfert.validerTransfertEnAttente(
        transfertId: transfert.id,
        magasinDestId: widget.magasinId,
        userData: widget.userData,
        modificationsQuantites: modifications,
        commentaireValidation: commentaire,
      );

      print('📊 Résultat validation: $resultat');

      if (resultat['success']) {
        _showSuccessSnackBar('Transfert validé avec succès !');
        await _chargerTransferts();

        // Réinitialiser les états de vue
        setState(() {
          _showDetails = false;
          _showRevoir = false;
          _transfertSelectionne = null;
          _transfertCompletSelectionne = null;
        });
      } else {
        _showErrorSnackBar('Erreur: ${resultat['message']}');
      }
    } catch (e) {
      print('💥 Erreur lors de la validation: $e');
      _showErrorSnackBar('Erreur lors de la validation: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  } // ===== 4. FONCTION ANNULER (AVEC WIDGET UNIVERSEL) =====

 void _onAnnuler(TransfertData transfert) async {
  if (!mounted) return;

  print('❌ ANNULER - Transfert: ${transfert.id}');

  bool isEntrant = transfert.magasinDestinationId == widget.magasinId;
  bool isEnAttente = transfert.status == 'pending';

  print('📍 Type: ${isEntrant ? 'Entrant' : 'Sortant'}, En attente: $isEnAttente');

  try {
    // Charger les détails du transfert pour le widget
    String collection;
    if (isEnAttente) {
      collection = isEntrant
          ? 'transferts_en_attente_entrants'
          : 'transferts_en_attente_sortants';
    } else {
      collection = isEntrant ? 'transferts_recus' : 'transferts_realises';
    }

    DocumentSnapshot doc = await FirebaseFirestore.instance
        .collection('magasins')
        .doc(widget.magasinId)
        .collection(collection)
        .doc(transfert.id)
        .get();

    if (!doc.exists) {
      _showErrorSnackBar('Impossible de charger les détails du transfert');
      return;
    }

    Map<String, dynamic> donneesCompletes = doc.data() as Map<String, dynamic>;

    // Déterminer le type d'annulation pour le widget universel
    String typeAnnulation;
    if (isEntrant && isEnAttente) {
      typeAnnulation = 'entrant_attente'; // Rejet
    } else if (!isEntrant && isEnAttente) {
      typeAnnulation = 'sortant_attente'; // Annulation simple
    } else {
      typeAnnulation = 'realise'; // Annulation avec restauration de stocks
    }

    print('🎯 Type d\'annulation: $typeAnnulation');

    // === CORRECTION : Récupération sécurisée du résultat ===
    final dynamic dialogResult = await AlertAnnulationTransfert.show(
      context: context,
      transfert: donneesCompletes,
      nomUtilisateur: widget.userData['nom'] ?? 'Utilisateur',
      typeAnnulation: typeAnnulation,
    );

    // === CONVERSION SÉCURISÉE DU RÉSULTAT ===
    Map<String, dynamic>? resultatAnnulation;
    
    if (dialogResult != null) {
      try {
        if (dialogResult is Map<String, dynamic>) {
          // Déjà le bon type
          resultatAnnulation = dialogResult;
        } else if (dialogResult is Map) {
          // Conversion de Map<dynamic, dynamic> vers Map<String, dynamic>
          resultatAnnulation = <String, dynamic>{};
          dialogResult.forEach((key, value) {
            if (key != null) {
              final String stringKey = key.toString();
              resultatAnnulation![stringKey] = value;
            }
          });
        }
      } catch (conversionError) {
        print('⚠️ Erreur de conversion du résultat: $conversionError');
        _showErrorSnackBar('Erreur de traitement du résultat');
        return;
      }
    }

    // === TRAITEMENT DU RÉSULTAT ===
    if (mounted && 
        resultatAnnulation != null && 
        resultatAnnulation['confirmed'] == true) {
      print('✅ Confirmation d\'annulation reçue');
      print('📝 Résultat: $resultatAnnulation');

      // Traiter selon le type d'annulation
      await _traiterAnnulationSelenType(
          transfert, typeAnnulation, resultatAnnulation);
    } else {
      print('❌ Annulation annulée par l\'utilisateur ou résultat invalide');
    }
  } catch (e, stackTrace) {
    print('💥 Erreur lors du chargement pour annulation: $e');
    print('Stack trace: $stackTrace');
    if (mounted) {
      _showErrorSnackBar('Erreur lors du chargement: $e');
    }
  }
}

Future<void> _traiterAnnulationSelenType(TransfertData transfert,
    String typeAnnulation, Map<String, dynamic> resultatAnnulation) async {
  try {
    setState(() => _isLoading = true);

    Map<String, dynamic> resultat;

    switch (typeAnnulation) {
      case 'entrant_attente':
        // REJET d'un transfert entrant en attente
        print('🔄 Traitement rejet transfert entrant...');
        
        // Extraction sécurisée du motif de rejet
        String motifRejet = 'Non spécifié';
        if (resultatAnnulation.containsKey('motifRejet')) {
          final motif = resultatAnnulation['motifRejet'];
          motifRejet = motif?.toString() ?? 'Non spécifié';
        }
        
        resultat = await _serviceTransfert.rejeterTransfertEnAttente(
          transfertId: transfert.id,
          magasinDestId: widget.magasinId,
          userData: widget.userData,
          motifRejet: motifRejet,
        );
        break;

      case 'sortant_attente':
        // ANNULATION d'un transfert sortant en attente
        print('🔄 Traitement annulation transfert sortant...');
        
        // Extraction sécurisée du motif d'annulation
        String motifAnnulation = 'Non spécifié';
        if (resultatAnnulation.containsKey('motifAnnulation')) {
          final motif = resultatAnnulation['motifAnnulation'];
          motifAnnulation = motif?.toString() ?? 'Non spécifié';
        }
        
        resultat = await _serviceTransfert.annulerTransfertEnAttenteSortant(
          transfertId: transfert.id,
          magasinSourceId: widget.magasinId,
          userData: widget.userData,
          motifAnnulation: motifAnnulation,
        );
        break;

      case 'realise':
      default:
        // ANNULATION d'un transfert déjà réalisé (avec restauration stocks)
        print('🔄 Traitement annulation transfert réalisé...');
        resultat = await _serviceTransfert.annulerTransfert(
          transfert.id,
          widget.magasinId,
          widget.userData,
        );
        break;
    }

    if (mounted) {
      if (resultat['success'] == true) {
        String message;
        switch (typeAnnulation) {
          case 'entrant_attente':
            message = 'Transfert rejeté avec succès !';
            break;
          case 'sortant_attente':
            message = 'Transfert annulé avec succès !';
            break;
          case 'realise':
          default:
            message = 'Transfert annulé avec succès ! Les stocks ont été restaurés.';
            break;
        }

        _showSuccessSnackBar(message);
        await _chargerTransferts();

        // Réinitialiser les états de vue
        setState(() {
          _showDetails = false;
          _showRevoir = false;
          _transfertSelectionne = null;
          _transfertCompletSelectionne = null;
        });
      } else {
        final errorMessage = resultat['message']?.toString() ?? 'Erreur inconnue';
        _showErrorSnackBar('Erreur: $errorMessage');
      }
    }
  } catch (e, stackTrace) {
    print('💥 Erreur lors du traitement de l\'annulation: $e');
    print('Stack trace: $stackTrace');
    if (mounted) {
      _showErrorSnackBar('Erreur lors de l\'annulation: $e');
    }
  } finally {
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }
}

  // ===== MÉTHODES UTILITAIRES POUR LES SNACKBARS =====
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  void _showInfoSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: Colors.orange,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      body: Stack(
        children: [
          Row(
            children: [
              // === PARTIE GAUCHE : LISTE DES TRANSFERTS ===
              Expanded(
                flex: 2,
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      right: BorderSide(color: Colors.grey, width: 0.5),
                    ),
                  ),
                  child: ListeTransfertComplete(
                    magasinCourantId: widget.magasinId,
                    magasinCourantNom: _magasinNom,
                    transferts: _transferts,
                    onVoirDetails: _onVoirDetails,
                    onValider: _onValider,
                    onAnnuler: _onAnnuler,
                    onRevoir: _onRevoir,
                    onRefresh: _chargerTransferts,
                    isLoading: _isLoading,
                  ),
                ),
              ),

              // === PARTIE DROITE : DÉTAILS ===
              Expanded(
                flex: 2,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _showDetails &&
                          _transfertCompletSelectionne != null &&
                          _transfertSelectionne != null
                      ? Container(
                          key: ValueKey('details_${_transfertSelectionne!.id}'),
                          child: VoirDetailsTranfertOrdi(
                            transfertSelectionne: _transfertCompletSelectionne,
                            onClose: () {
                              if (mounted) {
                                setState(() {
                                  _showDetails = false;
                                  _transfertSelectionne = null;
                                  _transfertCompletSelectionne = null;
                                });
                              }
                            },
                          ),
                        )
                      : Container(
                          key: const ValueKey('empty_details'),
                          child: _buildEmptyDetailsState(),
                        ),
                ),
              ),
            ],
          ),

          // === PANNEAU DE RÉVISION EN OVERLAY ===
          if (_showRevoir && _transfertCompletSelectionne != null)
            RevoirTransfert(
              transfert: _transfertCompletSelectionne!,
              nomUtilisateur: widget.userData['nom'] ?? 'Utilisateur',
              onValidated: (resultatRevision) async {
                await _traiterValidationTransfert(
                    _transfertSelectionne!, resultatRevision);
              },
              onClose: () {
                if (mounted) {
                  setState(() {
                    _showRevoir = false;
                    // Ne pas remettre automatiquement les détails
                  });
                }
              },
            ),
        ],
      ),
    );
  }

  // ===== WIDGET POUR L'ÉTAT VIDE DE LA ZONE DÉTAILS =====
  Widget _buildEmptyDetailsState() {
    return Container(
      color: Colors.grey.shade50,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(32),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.grey.shade200),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.info_outline,
                    size: 48,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Détails du transfert',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Sélectionnez un transfert dans la liste\npour voir ses détails ici',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade500,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.blue.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.withOpacity(0.2)),
                    ),
                    child: Column(
                      children: [
                        Icon(
                          Icons.lightbulb_outline,
                          color: Colors.blue.shade600,
                          size: 20,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Actions disponibles',
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '• REVOIR : Révision complète (panneau glissant)\n'
                          '• VALIDER : Validation avec modifications (dialog avancé)\n'
                          '• VOIR DÉTAILS : Consultation (panneau droite)\n'
                          '• ANNULER : Widget universel selon type de transfert',
                          style: TextStyle(
                            color: Colors.blue.shade600,
                            fontSize: 12,
                          ),
                          textAlign: TextAlign.left,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
