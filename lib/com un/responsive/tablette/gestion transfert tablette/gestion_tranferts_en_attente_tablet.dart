import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/services_transfert.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/annuler_tranfert_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/liste_transfert_en_attente.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/valider_transfert_ordi.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20transfert%20tablette/revoir_tranfert_tablette.dart';
import 'package:gestion_apps/com%20un/responsive/tablette/gestion%20transfert%20tablette/voir_les_details_tranfert_en_attente_tablet.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionTranfertsEnAttenteTablet extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel

  const GestionTranfertsEnAttenteTablet({
    super.key,
    required this.userData,
    required this.magasinId,
  });

  @override
  State<GestionTranfertsEnAttenteTablet> createState() =>
      _GestionTranfertsEnAttenteTabletState();
}

class _GestionTranfertsEnAttenteTabletState
    extends State<GestionTranfertsEnAttenteTablet> {
  final ServiceTransfert _serviceTransfert = ServiceTransfert();

  bool _isLoading = true;
  List<TransfertData> _transferts = [];
  String _magasinNom = '';

  // ===== ÉTATS POUR LA GESTION DES ÉCRANS TABLETTE =====
  bool _isDetailScreenOpen = false;
  bool _isRevoirScreenOpen = false;
  Map<String, dynamic>? _transfertCompletSelectionne;
  TransfertData? _transfertSelectionne;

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
      print("📱 Chargement des transferts pour magasin: ${widget.magasinId}");

      Map<String, dynamic> resultat =
          await _serviceTransfert.getAllTransfertsComplets(widget.magasinId);

      if (resultat['success']) {
        List<Map<String, dynamic>> transfertsData = resultat['transferts'];
        print("📊 Nombre de transferts reçus: ${transfertsData.length}");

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
      print('💥 Erreur lors du chargement des transferts: $e');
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

  // ===== 1. FONCTION VOIR DÉTAILS (ÉCRAN PLEIN ÉCRAN TABLETTE) =====
  void _onVoirDetails(TransfertData transfert) async {
    if (!mounted) return;

    print('🔍 VOIR DÉTAILS TABLETTE - Transfert: ${transfert.id}');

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

      if (doc.exists && mounted) {
        Map<String, dynamic> donneesCompletes =
            doc.data() as Map<String, dynamic>;

        // NAVIGATION AVEC PUSH - COMME DANS L'EXEMPLE QUI MARCHE
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => VoirLesDetailsTranfertEnAttenteTablet(
              transfert: donneesCompletes,
              onScreenOpen: () {
                print('📱 Écran détails tablette ouvert');
              },
              onScreenClose: () {
                print('📱 Écran détails tablette fermé');
                // Pas besoin de setState ici, la navigation gère tout
              },
            ),
          ),
        );
      } else {
        print('❌ Document non trouvé pour le transfert: ${transfert.id}');
        _showErrorSnackBar('Impossible de charger les détails du transfert');
      }
    } catch (e) {
      print('💥 Erreur lors du chargement des détails: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors du chargement des détails');
      }
    }
  }

  // ===== 2. FONCTION REVOIR (ÉCRAN PLEIN ÉCRAN TABLETTE) =====
  void _onRevoir(TransfertData transfert) async {
    if (!mounted) return;

    print('🔄 REVOIR TABLETTE - Transfert: ${transfert.id}');

    try {
      print('📊 Chargement des détails pour révision tablette...');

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

      if (doc.exists && mounted) {
        Map<String, dynamic> donneesCompletes =
            doc.data() as Map<String, dynamic>;

        print('✅ Données chargées, ouverture écran révision avec PUSH...');

        // NAVIGATION AVEC PUSH - SOLUTION QUI MARCHE
        Navigator.of(context)
            .push(
          MaterialPageRoute(
            builder: (context) => RevoirTransfertTablette(
              transfert: donneesCompletes,
              nomUtilisateur: widget.userData['nom'] ?? 'Utilisateur',
              onValidated: (resultatRevision) async {
                print('🔄 Validation reçue dans navigation push');
                await _traiterValidationTransfert(transfert, resultatRevision);
              },
              onScreenOpen: () {
                print('📱 Écran révision tablette ouvert');
              },
              onScreenClose: () {
                print('📱 Écran révision tablette fermé');
                // Pas besoin de setState, la navigation gère la fermeture
              },
            ),
          ),
        )
            .then((_) {
          // Callback appelé quand on revient de l'écran
          print('🔄 Retour de l\'écran de révision');
          // Optionnel: recharger les données si nécessaire
          // _chargerTransferts();
        });
      } else {
        print('❌ Document non trouvé pour le transfert: ${transfert.id}');
        _showErrorSnackBar('Impossible de charger les détails du transfert');
      }
    } catch (e) {
      print('💥 Erreur revoir tablette: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors de l\'ouverture de la révision: $e');
      }
    }
  }

  // ===== 3. FONCTION VALIDER (MÊME WIDGET QUE ORDI) =====
  void _onValider(TransfertData transfert) async {
    if (!mounted) return;

    print('✅ VALIDER TABLETTE - Transfert: ${transfert.id}');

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
      print('📊 Chargement des détails pour validation tablette...');

      // Charger les détails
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

        print('✅ Ouverture dialog de validation tablette...');

        // UTILISATION DU MÊME WIDGET QUE ORDI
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
        print('❌ Données incomplètes pour validation tablette');
        _showErrorSnackBar('Impossible de charger les données du transfert');
      }
    } catch (e) {
      print('💥 Erreur validation tablette: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors de la validation: $e');
      }
    }
  }

  // ===== TRAITEMENT DE LA VALIDATION CORRIGÉ =====
  Future<void> _traiterValidationTransfert(
      TransfertData transfert, Map<String, dynamic> resultatValidation) async {
    if (!resultatValidation['confirmed']) return;

    try {
      print('🔄 Traitement validation - DEBUT');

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

        // Recharger les transferts
        await _chargerTransferts();

        // Fermer l'écran de révision (navigation automatique)
        if (mounted) {
          Navigator.of(context).pop();
        }

        print('🔄 Traitement validation - FIN SUCCÈS');
      } else {
        _showErrorSnackBar('Erreur: ${resultat['message']}');
        print('🔄 Traitement validation - FIN ERREUR');
      }
    } catch (e) {
      print('💥 Erreur lors de la validation: $e');
      _showErrorSnackBar('Erreur lors de la validation: $e');
    }
  }

  // ===== 4. FONCTION ANNULER (MÊME WIDGET QUE ORDI) =====
  void _onAnnuler(TransfertData transfert) async {
    if (!mounted) return;

    print('❌ ANNULER TABLETTE - Transfert: ${transfert.id}');

    bool isEntrant = transfert.magasinDestinationId == widget.magasinId;
    bool isEnAttente = transfert.status == 'pending';

    print(
        '📍 Type: ${isEntrant ? 'Entrant' : 'Sortant'}, En attente: $isEnAttente');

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

      Map<String, dynamic> donneesCompletes =
          doc.data() as Map<String, dynamic>;

      // Déterminer le type d'annulation pour le widget universel
      String typeAnnulation;
      if (isEntrant && isEnAttente) {
        typeAnnulation = 'entrant_attente'; // Rejet
      } else if (!isEntrant && isEnAttente) {
        typeAnnulation = 'sortant_attente'; // Annulation simple
      } else {
        typeAnnulation = 'realise'; // Annulation avec restauration de stocks
      }

      print('🎯 Type d\'annulation tablette: $typeAnnulation');

      // UTILISATION DU MÊME WIDGET QUE ORDI
      final dynamic dialogResult = await AlertAnnulationTransfert.show(
        context: context,
        transfert: donneesCompletes,
        nomUtilisateur: widget.userData['nom'] ?? 'Utilisateur',
        typeAnnulation: typeAnnulation,
      );

      // Conversion sécurisée du résultat
      Map<String, dynamic>? resultatAnnulation;

      if (dialogResult != null) {
        try {
          if (dialogResult is Map<String, dynamic>) {
            resultatAnnulation = dialogResult;
          } else if (dialogResult is Map) {
            resultatAnnulation = <String, dynamic>{};
            dialogResult.forEach((key, value) {
              if (key != null) {
                final String stringKey = key.toString();
                resultatAnnulation![stringKey] = value;
              }
            });
          }
        } catch (conversionError) {
          print(
              '⚠️ Erreur de conversion du résultat tablette: $conversionError');
          _showErrorSnackBar('Erreur de traitement du résultat');
          return;
        }
      }

      if (mounted &&
          resultatAnnulation != null &&
          resultatAnnulation['confirmed'] == true) {
        print('✅ Confirmation d\'annulation tablette reçue');
        print('📝 Résultat: $resultatAnnulation');

        await _traiterAnnulationSelenType(
            transfert, typeAnnulation, resultatAnnulation);
      } else {
        print('❌ Annulation annulée par l\'utilisateur tablette');
      }
    } catch (e, stackTrace) {
      print('💥 Erreur lors du chargement pour annulation tablette: $e');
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
          print('🔄 Traitement rejet transfert entrant tablette...');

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
          print('🔄 Traitement annulation transfert sortant tablette...');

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
          // ANNULATION d'un transfert déjà réalisé
          print('🔄 Traitement annulation transfert réalisé tablette...');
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
              message =
                  'Transfert annulé avec succès ! Les stocks ont été restaurés.';
              break;
          }

          _showSuccessSnackBar(message);
          await _chargerTransferts();

          // Fermer les écrans tablette ouverts
          setState(() {
            _isDetailScreenOpen = false;
            _isRevoirScreenOpen = false;
            _transfertSelectionne = null;
            _transfertCompletSelectionne = null;
          });
        } else {
          final errorMessage =
              resultat['message']?.toString() ?? 'Erreur inconnue';
          _showErrorSnackBar('Erreur: $errorMessage');
        }
      }
    } catch (e, stackTrace) {
      print('💥 Erreur lors du traitement de l\'annulation tablette: $e');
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

  // ===== CALLBACKS POUR FERMETURE DES ÉCRANS TABLETTE (CORRIGÉS) =====
  void _onDetailScreenClose() {
    print('🔄 Fermeture écran détails tablette - DEBUT');

    // Délai pour s'assurer que la navigation du widget enfant est terminée
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        print('🔄 Fermeture écran détails tablette - setState');
        setState(() {
          _isDetailScreenOpen = false;
          _transfertSelectionne = null;
          _transfertCompletSelectionne = null;
        });
        print('🔄 Fermeture écran détails tablette - FIN');
      }
    });
  }

  void _onRevoirScreenClose() {
    print('🔄 Fermeture écran révision tablette - DEBUT');

    // Délai pour s'assurer que la navigation du widget enfant est terminée
    Future.delayed(const Duration(milliseconds: 100), () {
      if (mounted) {
        print('🔄 Fermeture écran révision tablette - setState');
        setState(() {
          _isRevoirScreenOpen = false;
          _transfertSelectionne = null;
          _transfertCompletSelectionne = null;
        });
        print('🔄 Fermeture écran révision tablette - FIN');
      }
    });
  }

  // ===== MÉTHODES UTILITAIRES POUR LES SNACKBARS =====
  void _showSuccessSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        ),
      );
    }
  }

  void _showErrorSnackBar(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        ),
      );
    }
  }

  // ===== BUILD METHOD CORRIGÉ =====
  @override
  Widget build(BuildContext context) {
    // PLUS BESOIN DE CONDITIONS COMPLEXES - JUSTE L'AFFICHAGE PRINCIPAL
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
            // ===== LISTE DES TRANSFERTS =====
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(24),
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
              ),
            ),
          ],
        ),
      ),
    );
  }
}
