import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/firebasedata/services_transfert.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/gestion%20transfert%20ordi/liste_transfert_en_attente.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20transfert%20phone/annuler_tranfert_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20transfert%20phone/liste_transfert_en_attente_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20transfert%20phone/revoir_tranfert_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20transfert%20phone/valider_transfert_phone.dart';
import 'package:gestion_apps/com%20un/responsive/telephone/gestion%20transfert%20phone/voir_les_details_tranfert_en_attente_phone.dart';
import 'package:gestion_apps/variable/couleur.dart';

class GestionTranfertsEnAttentePhone extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel

  const GestionTranfertsEnAttentePhone({
    super.key,
    required this.userData,
    required this.magasinId,
  });

  @override
  State<GestionTranfertsEnAttentePhone> createState() =>
      _GestionTranfertsEnAttentePhoneState();
}

class _GestionTranfertsEnAttentePhoneState
    extends State<GestionTranfertsEnAttentePhone> {
  final ServiceTransfert _serviceTransfert = ServiceTransfert();

  bool _isLoading = true;
  List<TransfertData> _transferts = [];
  String _magasinNom = '';

  @override
  void initState() {
    super.initState();
    print('📱 Initialisation GestionTranfertsEnAttentePhone');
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
      print('💥 Erreur lors du chargement des données magasin mobile: $e');
    }
  }

  Future<void> _chargerTransferts() async {
    setState(() {
      _isLoading = true;
    });

    try {
      print(
          "📱 Chargement des transferts mobile pour magasin: ${widget.magasinId}");

      Map<String, dynamic> resultat =
          await _serviceTransfert.getAllTransfertsComplets(widget.magasinId);

      if (resultat['success']) {
        List<Map<String, dynamic>> transfertsData = resultat['transferts'];
        print("📊 Nombre de transferts reçus mobile: ${transfertsData.length}");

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
      print('💥 Erreur lors du chargement des transferts mobile: $e');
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

  // ===== 1. FONCTION VOIR DÉTAILS (BOTTOM SHEET MOBILE) =====
  void _onVoirDetails(TransfertData transfert) async {
    if (!mounted) return;

    print('🔍 VOIR DÉTAILS MOBILE - Transfert: ${transfert.id}');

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

        // AFFICHAGE VIA BOTTOM SHEET MOBILE
        await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          isDismissible: true,
          enableDrag: true,
          backgroundColor: Colors.transparent,
          useSafeArea: true,
          builder: (context) => VoirLesDetailsTranfertEnAttentePhone(
            transfert: donneesCompletes,
            onSheetOpen: () {
              print('📱 Bottom sheet détails mobile ouvert');
            },
            onSheetClose: () {
              print('📱 Bottom sheet détails mobile fermé');
            },
          ),
        );
      } else {
        print(
            '❌ Document non trouvé pour le transfert mobile: ${transfert.id}');
        _showErrorSnackBar('Impossible de charger les détails du transfert');
      }
    } catch (e) {
      print('💥 Erreur lors du chargement des détails mobile: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors du chargement des détails');
      }
    }
  }

  // ===== 2. FONCTION REVOIR (BOTTOM SHEET MOBILE) =====
  void _onRevoir(TransfertData transfert) async {
    if (!mounted) return;

    print('🔄 REVOIR MOBILE - Transfert: ${transfert.id}');

    try {
      print('📊 Chargement des détails pour révision mobile...');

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

        // AFFICHAGE VIA BOTTOM SHEET MOBILE
        final resultat = await showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          isDismissible: true,
          enableDrag: true,
          backgroundColor: Colors.transparent,
          useSafeArea: true,
          builder: (context) => RevoirTransfertPhone(
            transfert: donneesCompletes,
            nomUtilisateur: widget.userData['nom'] ?? 'Utilisateur',
            onValidated: (resultatRevision) async {
              print('📋 Résultat révision mobile reçu: $resultatRevision');
              await _traiterValidationTransfert(transfert, resultatRevision);
            },
            onSheetOpen: () {
              print('📱 Bottom sheet révision mobile ouvert');
            },
            onSheetClose: () {
              print('📱 Bottom sheet révision mobile fermé');
            },
          ),
        );

        print('📊 Résultat bottom sheet révision: $resultat');
      } else {
        print('❌ Document non trouvé pour révision mobile: ${transfert.id}');
        _showErrorSnackBar('Impossible de charger les détails du transfert');
      }
    } catch (e) {
      print('💥 Erreur revoir mobile: $e');
      if (mounted) {
        _showErrorSnackBar('Erreur lors de l\'ouverture de la révision: $e');
      }
    }
  }

  // ===== 3. FONCTION VALIDER (ALERT MOBILE) =====
  void _onValider(TransfertData transfert) async {
    if (!mounted) return;

    print('✅ VALIDER MOBILE - Transfert: ${transfert.id}');

    bool estEntrantEnAttente =
        transfert.magasinDestinationId == widget.magasinId &&
            transfert.status == 'pending';

    if (!estEntrantEnAttente) {
      print('❌ Transfert non validable mobile - Status: ${transfert.status}');
      _showErrorSnackBar('Ce transfert ne peut pas être validé');
      return;
    }

    try {
      print('📊 Chargement des détails pour validation mobile...');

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

        print('✅ Ouverture alert validation mobile...');

        // UTILISATION DU WIDGET MOBILE
        Map<String, dynamic>? resultatValidation =
            await ValiderTransfertPhone.show(
          context: context,
          transfert: donneesCompletes,
          nomUtilisateur: widget.userData['nom'] ?? 'Utilisateur',
        );

        if (resultatValidation != null &&
            resultatValidation['confirmed'] == true) {
          await _traiterValidationTransfert(transfert, resultatValidation);
        }
      } else {
        print('❌ Données incomplètes pour validation mobile');
        _showErrorSnackBar('Impossible de charger les données du transfert');
      }
    } catch (e) {
      print('💥 Erreur validation mobile: $e');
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

      print(
          '🔄 Validation du transfert mobile avec résultat: $resultatValidation');

      Map<String, dynamic>? modifications =
          resultatValidation['modificationsQuantites'];
      String? commentaire = resultatValidation['commentaireValidation'];

      print('📋 Modifications mobile: $modifications');
      print('💬 Commentaire mobile: $commentaire');

      Map<String, dynamic> resultat =
          await _serviceTransfert.validerTransfertEnAttente(
        transfertId: transfert.id,
        magasinDestId: widget.magasinId,
        userData: widget.userData,
        modificationsQuantites: modifications,
        commentaireValidation: commentaire,
      );

      print('📊 Résultat validation mobile: $resultat');

      if (resultat['success']) {
        _showSuccessSnackBar('Transfert validé avec succès !');
        await _chargerTransferts();
      } else {
        _showErrorSnackBar('Erreur: ${resultat['message']}');
      }
    } catch (e) {
      print('💥 Erreur lors de la validation mobile: $e');
      _showErrorSnackBar('Erreur lors de la validation: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  // ===== 4. FONCTION ANNULER (ALERT MOBILE) =====
  void _onAnnuler(TransfertData transfert) async {
    if (!mounted) return;

    print('❌ ANNULER MOBILE - Transfert: ${transfert.id}');

    bool isEntrant = transfert.magasinDestinationId == widget.magasinId;
    bool isEnAttente = transfert.status == 'pending';

    print(
        '📍 Type mobile: ${isEntrant ? 'Entrant' : 'Sortant'}, En attente: $isEnAttente');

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

      // Déterminer le type d'annulation
      String typeAnnulation;
      if (isEntrant && isEnAttente) {
        typeAnnulation = 'entrant_attente'; // Rejet
      } else if (!isEntrant && isEnAttente) {
        typeAnnulation = 'sortant_attente'; // Annulation simple
      } else {
        typeAnnulation = 'realise'; // Annulation avec restauration de stocks
      }

      print('🎯 Type d\'annulation mobile: $typeAnnulation');

      // UTILISATION DU WIDGET MOBILE
      final dynamic dialogResult = await AnnulerTransfertPhone.show(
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
          print('⚠️ Erreur de conversion du résultat mobile: $conversionError');
          _showErrorSnackBar('Erreur de traitement du résultat');
          return;
        }
      }

      if (mounted &&
          resultatAnnulation != null &&
          resultatAnnulation['confirmed'] == true) {
        print('✅ Confirmation d\'annulation mobile reçue');
        print('📝 Résultat mobile: $resultatAnnulation');

        await _traiterAnnulationSelenType(
            transfert, typeAnnulation, resultatAnnulation);
      } else {
        print('❌ Annulation annulée par l\'utilisateur mobile');
      }
    } catch (e, stackTrace) {
      print('💥 Erreur lors du chargement pour annulation mobile: $e');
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
          print('🔄 Traitement rejet transfert entrant mobile...');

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
          print('🔄 Traitement annulation transfert sortant mobile...');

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
          print('🔄 Traitement annulation transfert réalisé mobile...');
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
        } else {
          final errorMessage =
              resultat['message']?.toString() ?? 'Erreur inconnue';
          _showErrorSnackBar('Erreur: $errorMessage');
        }
      }
    } catch (e, stackTrace) {
      print('💥 Erreur lors du traitement de l\'annulation mobile: $e');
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

  // ===== MÉTHODES UTILITAIRES POUR LES SNACKBARS MOBILE =====
  void _showSuccessSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.green.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.red.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 4),
        margin: const EdgeInsets.all(16),
      ),
    );
  }

  void _showInfoSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.info_outline, color: Colors.white, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(fontSize: 14),
              ),
            ),
          ],
        ),
        backgroundColor: Colors.orange.shade600,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.all(16),
      ),
    );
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
            // ===== HEADER MOBILE =====

            // ===== LISTE DES TRANSFERTS MOBILE =====
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade200, width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.04),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ListeTransfertMobile(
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
