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
// Importer le service de profil

class MesVentesOrdi extends StatefulWidget {
  final Map<String, dynamic> userData; // Info de l'utilisateur connecté
  final String magasinId; // ID du magasin actuel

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

  // Contrôleur pour le champ de recherche
  final TextEditingController _rechercheController = TextEditingController();

  // Vente sélectionnée
  Ventes? _venteSelectionnee;

  // Dates pour le filtre de période
  DateTime? _dateDebut;
  DateTime? _dateFin;

  // Flags de rôle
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

  // Vérifier le rôle de l'utilisateur avec ProfilService
  void _verifierRole() async {
    try {
      // Vérifier si les roleFlags sont déjà dans les userData
      if (widget.userData.containsKey('roleFlags') &&
          widget.userData['roleFlags'] is Map) {
        _roleFlags = Map<String, bool>.from(widget.userData['roleFlags']);
      } else {
        // Sinon, utiliser le service pour récupérer le profil avec les roleFlags
        var profilResult = await _profilService.getCurrentUserProfile();

        if (profilResult['success'] &&
            profilResult['data'] != null &&
            profilResult['data']['roleFlags'] != null) {
          _roleFlags =
              Map<String, bool>.from(profilResult['data']['roleFlags']);
        } else {
          // Valeurs par défaut si impossible d'obtenir les roleFlags
          _roleFlags = {
            'isAdmin': false,
            'isGerant': false,
            'isControleur': false,
          };
        }
      }

      // Mettre à jour les variables principales
      setState(() {
        _isAdmin = _roleFlags['isAdmin'] ?? false;
        _isGerant = _roleFlags['isGerant'] ?? false;
        _isControleur = _roleFlags['isControleur'] ?? false;
      });

      // Charger les ventes une fois les rôles vérifiés
      _chargerVentes();
    } catch (e) {
      print('Erreur lors de la vérification des rôles: $e');
      // Charger les ventes même en cas d'erreur
      _chargerVentes();
    }
  }

  // Charger les ventes selon les droits d'accès
  Future<void> _chargerVentes() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      String? vendeurId;

      // Si l'utilisateur n'est ni admin ni gérant, alors il ne voit que ses propres ventes
      if (!(_roleFlags['isAdmin'] ?? false) &&
          !(_roleFlags['isGerant'] ?? false) &&
          !(_roleFlags['isControleur'] ?? false)) {
        vendeurId = widget.userData['userId'];
      }
      // Sinon (admin ou gérant), il voit toutes les ventes (vendeurId reste null)

      // Utiliser ServiceVente pour récupérer l'historique
      var result = await _serviceVente.getHistoriqueVentes(
        widget.magasinId,
        dateDebut: _dateDebut,
        dateFin: _dateFin,
        vendeurId: vendeurId,
        limit: 100, // Ajustez selon vos besoins
      );

      List<Ventes> ventes = [];

      for (var venteData in result) {
        // Vérifier que ce n'est pas un message d'erreur
        if (venteData.containsKey('error')) {
          setState(() {
            _errorMessage = venteData['message'] ?? 'Erreur inconnue';
          });
          continue;
        }

        // Convertir les données Firestore en objets Ventes
        List<ModelProduitVentes> produits = [];

        if (venteData.containsKey('produits') &&
            venteData['produits'] is List) {
          for (var produitData in venteData['produits']) {
            produits.add(ModelProduitVentes(
              idProduit: produitData['idProduit'] ?? '',
              nomProduit: produitData['nomProduit'] ?? '',
              unite: produitData['unite'] ?? '',
              qteProduit: produitData['qteProduit'] ?? 0,
              prixVente: produitData['prixVente'] ?? 0,
              prixAchat: produitData['prixAchat'] ?? 0,
              prixTotalProduit: produitData['prixTotalProduit'] ?? 0,
            ));
          }
        }

        ventes.add(Ventes(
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
        ));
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
    // Cette méthode s'appliquera aux données déjà chargées
    final String requete = _rechercheController.text.toLowerCase();

    if (requete.isEmpty) {
      // Recharger simplement les ventes avec les autres filtres
      _chargerVentes();
      return;
    }

    // Filtrer localement les ventes déjà chargées
    setState(() {
      _ventesAffichees = _ventesAffichees.where((vente) {
        // Recherche dans ID, vendeur, montant
        bool matchID = vente.idVente.toLowerCase().contains(requete);
        bool matchVendeur = vente.nomVendeur.toLowerCase().contains(requete);
        bool matchMontant = vente.totalVente.toString().contains(requete);

        // Recherche dans les produits
        bool matchProduit = vente.produits
            .any((prod) => prod.nomProduit.toLowerCase().contains(requete));

        return matchID || matchVendeur || matchMontant || matchProduit;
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
                  right: BorderSide(
                    color: Colors.grey.shade300,
                    width: 1,
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Barre de filtre et recherche
                  Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Titre et compteur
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
                                      horizontal: 12, vertical: 6),
                                  decoration: BoxDecoration(
                                    color: AppColors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                        color:
                                            AppColors.orange.withOpacity(0.3)),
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
                                // Bouton pour réinitialiser les filtres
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

                        // Sélecteur de période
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

                        // Champ de recherche unique
                        ModelChampsDeRecherche(
                          controller: _rechercheController,
                          hintText: 'Rechercher par vendeur, produit...',
                          onChanged: (_) => _appliquerRechercheTextuelle(),
                          backgroundColor: Colors.grey.shade100,
                        ),
                      ],
                    ),
                  ),

                  // Liste des ventes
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
                                      // Utiliser le ModelVente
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
                                          // Gérer les actions du menu
                                          switch (action) {
                                            case 'view':
                                              // Voir les détails
                                              setState(() {
                                                _venteSelectionnee = vente;
                                              });
                                              break;
                                            case 'edit':
                                              _modifierVente(vente);
                                              break;
                                            case 'print':
                                              // Imprimer la facture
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

  // Fonction pour afficher la confirmation de suppression d'une vente
  void _showDeleteConfirmation(Ventes vente) {
    bool canDelete = _isAdmin || _isGerant;
    if (!canDelete) {
      _afficherMessagePermission();
      return;
    }
    // Capture du contexte actuel pour une utilisation sécurisée
    final BuildContext currentContext = context;

    showDialog(
      context: currentContext,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: AppColors.blanc,
        title: const Text(
          'Supprimer la vente',
          style: TextStyle(
              fontWeight: FontWeight.bold, color: AppColors.gris, fontSize: 18),
        ),
        content: Container(
          width: MediaQuery.of(dialogContext).size.width * 0.6,
          constraints: const BoxConstraints(
            maxWidth: 400,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Contenu existant - aucun changement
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
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.gris,
                ),
              ),
              const SizedBox(height: 8),

              // Détails de la vente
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

              // Avertissement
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
                        style: const TextStyle(
                          color: AppColors.gris,
                        ),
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
              // Bouton Annuler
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

              // Bouton Supprimer
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    // Fermer la boîte de dialogue
                    Navigator.pop(dialogContext);

                    // Appeler la méthode améliorée pour supprimer la vente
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
      Ventes vente, BuildContext currentContext) async {
    // Vérifier si le contexte est toujours valide
    if (!mounted) return;

    // Afficher un dialogue de chargement
    showDialog(
      context: currentContext,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(color: AppColors.orange),
              const SizedBox(width: 20),
              const Text("Suppression en cours...")
            ],
          ),
        );
      },
    );

    try {
      // Logs de débogage
      print('Suppression de la vente:');
      print('ID Vente: ${vente.idVente}');
      print('ID Magasin: ${widget.magasinId}');

      // Utiliser le nouveau service pour supprimer la vente
      Map<String, dynamic> result = await _serviceVente.supprimerVente(
          vente.idVente,
          widget.magasinId,
          widget.userData // Ajout du paramètre manquant
          );

      // Fermer le dialogue de chargement
      if (mounted) {
        Navigator.of(currentContext, rootNavigator: true).pop();
      }

      // Vérifier si le widget est toujours monté
      if (!mounted) return;

      print('Résultat: ${result['success']} - ${result['message']}');

      if (result['success']) {
        // Rafraîchir la liste des ventes
        await _chargerVentes();

        // Afficher un message de succès
        ScaffoldMessenger.of(currentContext).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );

        // Si la vente sélectionnée est celle supprimée, la déselectionner
        setState(() {
          if (_venteSelectionnee?.idVente == vente.idVente) {
            _venteSelectionnee = null;
          }
        });
      } else {
        // Afficher le message d'erreur
        ScaffoldMessenger.of(currentContext).showSnackBar(
          SnackBar(
            content: Text(result['message']),
            backgroundColor: Colors.red,
            duration: const Duration(seconds: 4),
          ),
        );
      }
    } catch (e) {
      // Fermer le dialogue de chargement en cas d'erreur
      if (mounted) {
        Navigator.of(currentContext, rootNavigator: true).pop();
      }

      // Vérifier si le widget est toujours monté
      if (!mounted) return;

      // Log l'erreur
      print('Erreur lors de la suppression: $e');

      // Gérer les erreurs
      ScaffoldMessenger.of(currentContext).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la suppression: ${e.toString()}'),
          backgroundColor: Colors.red,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  // Méthode pour l'impression de la vente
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

  // Méthode pour modifier une vente
  void _modifierVente(Ventes vente) {
    bool canEdit = _isAdmin || _isGerant;
    if (!canEdit) {
      _afficherMessagePermission();
      return;
    }
    // Afficher le panneau de modification
    showDialog(
      context: context,
      barrierColor: Colors.black54,
      builder: (context) => Stack(
        children: [
          // Overlay pour fermer le panneau en cliquant à l'extérieur
          GestureDetector(
            onTap: () => Navigator.pop(context),
            child: Container(color: Colors.transparent),
          ),
          // Le panneau de modification
          PanierModifierVentes(
            vente: vente,
            width: MediaQuery.of(context).size.width * 0.3,
            userData: widget.userData,
            magasinId: widget.magasinId,
            onVenteModified: (venteModifiee) async {
              // Fermer le dialogue
              Navigator.pop(context);

              try {
                // Préparer les données pour la modification
                 final Ventes vente = venteModifiee as Ventes;
                List<ModelProduitVentes> nouveauxProduits =
                    vente.produits ?? [];
                num nouveauMontantVerse = vente.montantVerse ?? 0;

                // Appeler le service de modification
                Map<String, dynamic> result = await _serviceVente.modifierVente(
                  venteId: vente.idVente,
                  magasinId: widget.magasinId,
                  nouveauxProduits: nouveauxProduits,
                  montantVerse: nouveauMontantVerse,
                  userData: widget.userData,
                );

                if (result['success']) {
                  // Rafraîchir les données
                  _chargerVentes();
                  // Notification de succès
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(result['message']),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  // Notification d'erreur
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(result['message']),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              } catch (e) {
                // Gérer les erreurs
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content:
                        Text('Erreur lors de la modification: ${e.toString()}'),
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
