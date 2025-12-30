import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/directs/imprimer_pdf_ventes.dart';
import 'package:gestion_apps/com%20un/directs/panier_modifier_ventes.dart';
import 'package:gestion_apps/com%20un/firebasedata/Profil_service.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_vente.dart';
import 'package:gestion_apps/com%20un/models/model_champs_de_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_ventes.dart';
import 'package:gestion_apps/com%20un/models/selecteur_de_periode.dart';
import 'package:gestion_apps/com%20un/responsive/ordinateur/details_ventes_ordi.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class MesVentesOrdi extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String magasinId;

  const MesVentesOrdi({
    Key? key,
    required this.userData,
    required this.magasinId,
  }) : super(key: key);

  @override
  State<MesVentesOrdi> createState() => _MesVentesOrdiState();
}

class _MesVentesOrdiState extends State<MesVentesOrdi> {
  final ServiceVente _serviceVente = ServiceVente();

  List<Ventes> _ventesAffichees = [];
  bool _isLoading = true;
  String _errorMessage = '';

  final TextEditingController _rechercheController = TextEditingController();

  Ventes? _venteSelectionnee;

  DateTime? _dateDebut;
  DateTime? _dateFin;

  final ProfilService _profilService = ProfilService();
  Map<String, bool> _roleFlags = {};
  bool _isGerant = false;
  bool _isAdmin = false;
  bool _isControleur = false;

  @override
  void initState() {
    super.initState();
    _verifierRole();
  }

  void _verifierRole() async {
    try {
      if (widget.userData.containsKey('roleFlags') &&
          widget.userData['roleFlags'] is Map) {
        _roleFlags = Map<String, bool>.from(widget.userData['roleFlags']);
      } else {
        var profilResult = await _profilService.getCurrentUserProfile();

        if (profilResult['success'] &&
            profilResult['data'] != null &&
            profilResult['data']['roleFlags'] != null) {
          _roleFlags = Map<String, bool>.from(
            profilResult['data']['roleFlags'],
          );
        } else {
          _roleFlags = {
            'isAdmin': false,
            'isGerant': false,
            'isControleur': false,
          };
        }
      }

      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
        _isControleur = _roleFlags['isControleur'] ?? false;
      });

      _chargerVentes();
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      _chargerVentes();
    }
  }

  Future<void> _chargerVentes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      String? vendeurId;

      if (!(_roleFlags['isAdmin'] ?? false) &&
          !(_roleFlags['isGerant'] ?? false) &&
          !(_roleFlags['isControleur'] ?? false)) {
        vendeurId = widget.userData['userId'];
      }

      var result = await _serviceVente.getHistoriqueVentes(
        widget.magasinId,
        dateDebut: _dateDebut,
        dateFin: _dateFin,
        vendeurId: vendeurId,
        limit: 100,
      );

      List<Ventes> ventes = [];

      for (var venteData in result) {
        if (venteData.containsKey('error')) {
          setState(() {
            _errorMessage = venteData['message'] ?? 'Erreur inconnue';
          });
          continue;
        }

        List<ModelProduitVentes> produits = [];

        if (venteData.containsKey('produits') &&
            venteData['produits'] is List) {
          for (var produitData in venteData['produits']) {
            produits.add(
              ModelProduitVentes(
                idProduit: produitData['idProduit'] ?? '',
                nomProduit: produitData['nomProduit'] ?? '',
                unite: produitData['unite'] ?? '',
                qteProduit: produitData['qteProduit'] ?? 0,
                prixVente: produitData['prixVente'] ?? 0,
                prixAchat: produitData['prixAchat'] ?? 0,
                prixTotalProduit: produitData['prixTotalProduit'] ?? 0,
              ),
            );
          }
        }

        ventes.add(
          Ventes(
            idVente: venteData['idVente'] ?? venteData['id'] ?? '',
            totalVente: venteData['totalVente'] ?? 0,
            date: venteData['date'] is Timestamp
                ? venteData['date'].toDate()
                : DateTime.now(),
            idMagasin: venteData['idMagasin'] ?? '',
            idVendeur: venteData['idVendeur'] ?? '',
            nomVendeur: venteData['nomVendeur'] ?? '',
            produits: produits,
            monnaie: venteData['monnaie'] ?? 0,
            montantVerse: venteData['montantVerse'] ?? 0,
            // Charger les informations du client
            idClient: venteData['idClient'],
            nomClient: venteData['nomClient'],
            contactClient: venteData['contactClient'],
            avecClient: venteData['avecClient'] ?? false,
          ),
        );
      }

      setState(() {
        _ventesAffichees = ventes;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors du chargement des ventes: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  void _filtrerParPeriode(DateTime debut, DateTime fin) {
    setState(() {
      _dateDebut = debut;
      _dateFin = fin;
    });

    _chargerVentes();
  }

  void _appliquerRechercheTextuelle() {
    final String requete = _rechercheController.text.toLowerCase();

    if (requete.isEmpty) {
      _chargerVentes();
      return;
    }

    setState(() {
      _ventesAffichees = _ventesAffichees.where((vente) {
        bool matchID = vente.idVente.toLowerCase().contains(requete);
        bool matchVendeur = vente.nomVendeur.toLowerCase().contains(requete);
        bool matchMontant = vente.totalVente.toString().contains(requete);

        bool matchProduit = vente.produits.any(
          (prod) => prod.nomProduit.toLowerCase().contains(requete),
        );

        // Recherche dans le nom du client si présent
        bool matchClient = false;
        if (vente.nomClient != null && vente.nomClient!.isNotEmpty) {
          matchClient = vente.nomClient!.toLowerCase().contains(requete);
        }

        return matchID ||
            matchVendeur ||
            matchMontant ||
            matchProduit ||
            matchClient;
      }).toList();
    });
  }

  void _reinitialiserFiltres() {
    setState(() {
      _dateDebut = null;
      _dateFin = null;
      _rechercheController.clear();
    });

    _chargerVentes();
  }

  @override
  void dispose() {
    _rechercheController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          // Partie gauche - Liste des ventes (2/3 de l'écran)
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
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              (_roleFlags['isAdmin'] ?? false) ||
                                      (_roleFlags['isGerant'] ?? false)
                                  ? 'Liste de toutes les ventes'
                                  : 'Liste de mes ventes',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.orange,
                              ),
                            ),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.orange.withOpacity(0.3),
                                    ),
                                  ),
                                  child: Text(
                                    '${_ventesAffichees.length} vente${_ventesAffichees.length > 1 ? 's' : ''}',
                                    style: TextStyle(
                                      fontSize: 14,
                                      fontWeight: FontWeight.w500,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                IconButton(
                                  icon: const Icon(Icons.refresh),
                                  onPressed: _reinitialiserFiltres,
                                  tooltip: 'Réinitialiser les filtres',
                                  color: AppColors.gris,
                                ),
                              ],
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        Row(
                          children: [
                            Text(
                              'Période : ',
                              style: TextStyle(
                                fontWeight: FontWeight.w500,
                                color: Colors.grey[700],
                              ),
                            ),
                            const SizedBox(width: 8),
                            SelecteurDePeriode(
                              startDate: _dateDebut,
                              endDate: _dateFin,
                              onPeriodSelected: _filtrerParPeriode,
                              selectedColor: AppColors.orange,
                            ),
                          ],
                        ),

                        const SizedBox(height: 16),

                        ModelChampsDeRecherche(
                          controller: _rechercheController,
                          hintText:
                              'Rechercher par vendeur, client, produit...',
                          onChanged: (_) => _appliquerRechercheTextuelle(),
                          backgroundColor: Colors.grey.shade100,
                        ),
                      ],
                    ),
                  ),

                  Expanded(
                    child: _isLoading
                        ? Center(
                            child: CircularProgressIndicator(
                              color: AppColors.orange,
                            ),
                          )
                        : _errorMessage.isNotEmpty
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
                                  onPressed: _chargerVentes,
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
                        : _ventesAffichees.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.search_off,
                                  size: 64,
                                  color: Colors.grey[400],
                                ),
                                const SizedBox(height: 16),
                                Text(
                                  'Aucune vente trouvée',
                                  style: TextStyle(
                                    fontSize: 16,
                                    color: Colors.grey[600],
                                  ),
                                ),
                              ],
                            ),
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.all(16),
                            itemCount: _ventesAffichees.length,
                            itemBuilder: (context, index) {
                              final vente = _ventesAffichees[index];
                              return ModelVente(
                                id: vente.idVente,
                                date: vente.date,
                                totalVente: vente.totalVente.toDouble(),
                                nombreProduits: vente.produits.length,
                                height: 90,
                                devise: 'FCFA',
                                onTap: () {
                                  setState(() {
                                    _venteSelectionnee = vente;
                                  });
                                },
                                onMenuTap: (action) {
                                  switch (action) {
                                    case 'view':
                                      setState(() {
                                        _venteSelectionnee = vente;
                                      });
                                      break;
                                    case 'edit':
                                      _modifierVente(vente);
                                      break;
                                    case 'print':
                                      _imprimerVente(vente, context);
                                      break;
                                    case 'delete':
                                      _showDeleteConfirmation(vente);
                                      break;
                                  }
                                },
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          ),

          // Partie droite - Détails de la vente (1/3 de l'écran)
          Expanded(
            flex: 3,
            child: _venteSelectionnee == null
                ? Container(
                    color: Colors.grey[50],
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.receipt_long,
                            size: 64,
                            color: Colors.grey[300],
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Sélectionnez une vente pour voir les détails',
                            style: TextStyle(
                              color: Colors.grey[600],
                              fontSize: 16,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : DetailVentesOrdi(vente: _venteSelectionnee!),
          ),
        ],
      ),
    );
  }

  void _afficherMessagePermission() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Vous n\'avez pas les droits pour effectuer cette action',
        ),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _showDeleteConfirmation(Ventes vente) {
    bool canDelete = _isAdmin || _isGerant;
    if (!canDelete) {
      _afficherMessagePermission();
      return;
    }

    final BuildContext currentContext = context;

    showDialog(
      context: currentContext,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Supprimer la vente',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: AppColors.gris,
            fontSize: 18,
          ),
        ),
        content: Container(
          width: MediaQuery.of(dialogContext).size.width * 0.6,
          constraints: const BoxConstraints(maxWidth: 400),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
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
              const Text(
                'Êtes-vous sûr de vouloir supprimer cette vente :',
                style: TextStyle(fontSize: 16, color: AppColors.gris),
              ),
              const SizedBox(height: 8),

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
                      'Vente: ${vente.idVente}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: AppColors.gris,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Date: ${DateFormat('dd/MM/yyyy à HH:mm').format(vente.date)}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Vendeur: ${vente.nomVendeur}',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.grey.shade700,
                      ),
                    ),
                    // Afficher le client si présent
                    if (vente.nomClient != null && vente.nomClient!.isNotEmpty)
                      Column(
                        children: [
                          const SizedBox(height: 4),
                          Text(
                            'Client: ${vente.nomClient}',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade700,
                            ),
                          ),
                        ],
                      ),
                    const SizedBox(height: 4),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'Montant: ${NumberFormat("#,##0", "fr_FR").format(vente.totalVente)} FCFA',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey.shade700,
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '• ${vente.produits.length} produit(s)',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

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
                        'Cette vente contient ${vente.produits.length} produit(s). La suppression affectera l\'historique et les statistiques.',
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
              Expanded(
                child: TextButton(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                  },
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

              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(dialogContext);
                    _executeDeleteVente(vente, currentContext);
                  },
                  icon: const Icon(
                    Icons.delete_outline,
                    color: Colors.white,
                    size: 18,
                  ),
                  label: const Text(
                    'SUPPRIMER',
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

  Future<void> _executeDeleteVente(
    Ventes vente,
    BuildContext currentContext,
  ) async {
    if (!mounted) return;

    showDialog(
      context: currentContext,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(color: AppColors.orange),
              const SizedBox(width: 20),
              const Text("Suppression en cours..."),
            ],
          ),
        );
      },
    );

    try {
      print('Suppression de la vente:');
      print('ID Vente: ${vente.idVente}');
      print('ID Magasin: ${widget.magasinId}');

      Map<String, dynamic> result = await _serviceVente.supprimerVente(
        vente.idVente,
        widget.magasinId,
        widget.userData,
      );

      if (mounted) {
        Navigator.of(currentContext, rootNavigator: true).pop();
      }

      if (!mounted) return;

      print('Résultat: ${result['success']} - ${result['message']}');

      if (result['success']) {
        await _chargerVentes();

        ScaffoldMessenger.of(currentContext).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        setState(() {
          if (_venteSelectionnee?.idVente == vente.idVente) {
            _venteSelectionnee = null;
          }
        });
      } else {
        ScaffoldMessenger.of(currentContext).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(currentContext, rootNavigator: true).pop();
      }

      if (!mounted) return;

      print('Erreur lors de la suppression: $e');

      ScaffoldMessenger.of(currentContext).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la suppression: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _imprimerVente(Ventes vente, BuildContext context) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => ImprimerPdfVentes(
          vente: vente,
          title: 'Impression de la vente ${vente.idVente}',
          logoPath: 'assets/images/ilhami.png',
        ),
      ),
    );
  }

  void _modifierVente(Ventes vente) {
    bool canEdit = _isAdmin || _isGerant;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }

    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Stack(
        children: [
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(color: Colors.transparent),
          ),
          PanierModifierVentes(
            vente: vente,
            width: MediaQuery.of(context).size.width * 0.3,
            userData: widget.userData,
            magasinId: widget.magasinId,
            onVenteModified: (venteModifiee) async {
              Navigator.pop(context);

              try {
                final Ventes vente = venteModifiee as Ventes;
                List<ModelProduitVentes> nouveauxProduits =
                    vente.produits ?? [];
                num nouveauMontantVerse = vente.montantVerse ?? 0;

                // Appel au service avec les informations du client
                Map<String, dynamic> result = await _serviceVente.modifierVente(
                  venteId: vente.idVente,
                  magasinId: widget.magasinId,
                  nouveauxProduits: nouveauxProduits,
                  montantVerse: nouveauMontantVerse,
                  userData: widget.userData,
                  // Nouveaux paramètres pour le client
                  idClient: vente.idClient,
                  nomClient: vente.nomClient,
                  contactClient: vente.contactClient,
                );

                if (result['success']) {
                  _chargerVentes();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(result['message']),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(result['message']),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Erreur lors de la modification: ${e.toString()}',
                    ),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            onClose: () => Navigator.pop(context),
          ),
        ],
      ),
    );
  }
}
