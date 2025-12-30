import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModifierClientPhone extends StatefulWidget {
  final Client client;
  final Function(Client) onModified;
  final String magasinId;
  final int? rank;

  const ModifierClientPhone({
    Key? key,
    required this.client,
    required this.onModified,
    required this.magasinId,
    this.rank,
  }) : super(key: key);

  @override
  State<ModifierClientPhone> createState() => _ModifierClientPhoneState();
}

class _ModifierClientPhoneState extends State<ModifierClientPhone> {
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  String? _selectedVille;
  String? _selectedImage;
  String? _clientType;
  bool _isActive = true;
  bool _isSubmitting = false;
  final FirebaseHelper _firebaseHelper = FirebaseHelper();

  // Données pour les sélections
  final DonneesTableau _donneesvilles = DonneesTableau();
  final List<String> _typesClient = [
    'Particulier',
    'Entreprise',
    'Revendeur',
    'VIP'
  ];

  @override
  void initState() {
    super.initState();

    // Initialiser les contrôleurs avec les données du client
    _nomController.text = widget.client.nomClient;
    _phoneController.text = widget.client.contact;
    _selectedVille = widget.client.ville;
    _selectedImage = widget.client.photoUrl;
    _clientType = widget.client.typeClient;
    _isActive = widget.client.isActive;
  }

  @override
  void dispose() {
    _nomController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Sauvegarder les modifications
  void _saveModifications() async {
    // Vérifier que les champs requis sont remplis
    if (_nomController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _selectedVille == null ||
        _clientType == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Veuillez remplir tous les champs obligatoires'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      // Créer un client modifié (conserver l'ID et la date d'origine)
      final modifiedClient = Client(
        idClient: widget.client.idClient,
        nomClient: _nomController.text,
        contact: _phoneController.text,
        ville: _selectedVille!,
        photoUrl: _selectedImage ?? '',
        typeClient: _clientType!,
        isActive: _isActive,
        idMagasin: widget.client.idMagasin,
        nomMagasin: widget.client.nomMagasin,
        date: widget.client.date, // Conserver la date d'origine
      );

      // Préparer les données à mettre à jour dans Firebase
      final Map<String, dynamic> clientData = {
        'nomClient': modifiedClient.nomClient,
        'contact': modifiedClient.contact,
        'ville': modifiedClient.ville,
        'photoUrl': modifiedClient.photoUrl,
        'typeClient': modifiedClient.typeClient,
        'isActive': modifiedClient.isActive,
        // Ne pas mettre à jour la date de création, l'idMagasin et le nomMagasin
      };

      // Vérifier que l'ID du client est disponible
      if (modifiedClient.idClient != null &&
          modifiedClient.idClient!.isNotEmpty) {
        // Mettre à jour le client dans la collection des clients du magasin
        await _firebaseHelper.updateDocument(
          collectionPath: 'magasins/${widget.magasinId}/clients',
          documentId: modifiedClient.idClient!,
          data: clientData,
          merge: true,
        );
      }

      // Désactiver l'état de soumission
      setState(() {
        _isSubmitting = false;
      });

      // Appeler le callback de modification
      widget.onModified(modifiedClient);

      // Afficher confirmation
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Client modifié avec succès'),
            backgroundColor: Colors.green,
          ),
        );
      }

      // Fermer le panneau
      Navigator.of(context).pop();
    } catch (e) {
      // Réactiver les boutons
      setState(() {
        _isSubmitting = false;
      });

      // Afficher l'erreur
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la modification: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getRankColor(int rank) {
    if (rank == 1) return Colors.amber.shade600; // Or (1er)
    if (rank == 2) return Colors.blueGrey.shade400; // Argent (2e)
    if (rank == 3) return Colors.brown.shade400; // Bronze (3e)
    if (rank <= 10) return Colors.indigo.shade400; // Top 10
    return Colors.grey.shade600; // Autres rangs
  }

  @override
  Widget build(BuildContext context) {
    // Liste des villes
    final List<String> _villes = _donneesvilles.ville;

    return DraggableScrollableSheet(
      initialChildSize: 0.9, // Commence à 90% de la hauteur de l'écran
      minChildSize: 0.5, // Peut être réduit à 50% minimum
      maxChildSize: 0.95, // Peut être étendu jusqu'à 95% maximum
      expand: false,
      builder: (context, scrollController) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(20),
            topRight: Radius.circular(20),
          ),
        ),
        child: Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Poignée du bottom sheet
                Center(
                  child: Container(
                    margin: const EdgeInsets.only(top: 12),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),

                // En-tête avec titre et badge
                // NOUVEAU - En-tête simplifié dans le style de la carte de fidélité
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: const BoxDecoration(
                    border: Border(
                      bottom: BorderSide(
                        color: Color(0xFFEEEEEE),
                        width: 1,
                      ),
                    ),
                  ),
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        // Afficher le badge de rang si disponible (en plus petit)
                        if (widget.rank != null && widget.rank! <= 10)
                          Container(
                            margin: const EdgeInsets.only(right: 8),
                            width: 22,
                            height: 22,
                            decoration: BoxDecoration(
                              color: _getRankColor(widget.rank!),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  blurRadius: 2,
                                  spreadRadius: 0,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                '#${widget.rank}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 10,
                                ),
                              ),
                            ),
                          ),
                        Text(
                          'Modifier ${widget.client.nomClient}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w500,
                            color: AppColors.orange,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                // Contenu du formulaire
                Expanded(
                  child: SingleChildScrollView(
                    controller: scrollController,
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // // Section pour l'image
                        // Center(
                        //   child: SizedBox(
                        //     width: 140,
                        //     height: 140,
                        //     child: ImageForm(
                        //       initialImage: _selectedImage,
                        //       onImageSelected: (image) {
                        //         setState(() {
                        //           _selectedImage = image;
                        //         });
                        //       },
                        //       label: 'Photo client',
                        //     ),
                        //   ),
                        // ),

                        const SizedBox(height: 20),

                        // Nom du client
                        ModelChampsAvecSuffixe(
                          controller: _nomController,
                          hint: 'Nom complet du client',
                          prefixIcon: Icons.person_outline,
                          onTap: () {},
                        ),

                        const SizedBox(height: 16),

                        // Téléphone
                        ModelChampsAvecSuffixe(
                          controller: _phoneController,
                          hint: 'Téléphone',
                          prefixIcon: Icons.phone,
                          keyboardType: TextInputType.phone,
                          onTap: () {},
                        ),

                        const SizedBox(height: 16),

                        // Sélection de la ville
                        ChampsSelectionAvecRecherche(
                          availableOptions: _villes,
                          selectedOption: _selectedVille,
                          onOptionSelected: (value) {
                            setState(() {
                              _selectedVille = value;
                            });
                          },
                          hint: 'Sélectionner une ville',
                          searchHint: 'Rechercher une ville...',
                          dialogTitle: 'Sélectionner une ville',
                          prefixIcon: Icons.location_city,
                          showSuffixIcon: false,
                        ),

                        const SizedBox(height: 20),

                        // Statut du client (actif/inactif)
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.grey.shade50,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: Colors.grey.shade200),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.sync_alt,
                                color: AppColors.gris,
                                size: 18,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      'Statut du client',
                                      style: TextStyle(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 13,
                                        color: AppColors.gris,
                                      ),
                                    ),
                                    SizedBox(height: 2),
                                    Text(
                                      'Activer ou désactiver ce client',
                                      style: TextStyle(
                                        fontSize: 11,
                                        color: Colors.grey,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Switch(
                                value: _isActive,
                                onChanged: (value) {
                                  setState(() {
                                    _isActive = value;
                                  });
                                },
                                activeColor: AppColors.vert,
                              ),
                            ],
                          ),
                        ),

                        const SizedBox(height: 20),

                        // Titre de la section Type de client
                        const Text(
                          'TYPE DE CLIENT',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gris,
                          ),
                        ),

                        const SizedBox(height: 10),

                        // Grille des types de client
                        GridView.builder(
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          gridDelegate:
                              const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            childAspectRatio: 2.5,
                            crossAxisSpacing: 10,
                            mainAxisSpacing: 10,
                          ),
                          itemCount: _typesClient.length,
                          itemBuilder: (context, index) {
                            final type = _typesClient[index];
                            final isSelected = _clientType == type;

                            return GestureDetector(
                              onTap: () {
                                setState(() {
                                  _clientType = type;
                                });
                              },
                              child: Container(
                                decoration: BoxDecoration(
                                  color: isSelected
                                      ? AppColors.orange.withOpacity(0.1)
                                      : Colors.white,
                                  borderRadius: BorderRadius.circular(6),
                                  border: Border.all(
                                    color: isSelected
                                        ? AppColors.orange
                                        : Colors.grey.shade300,
                                    width: isSelected ? 1.5 : 1,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    type,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: isSelected
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                      color: isSelected
                                          ? AppColors.orange
                                          : AppColors.gris,
                                    ),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),

                // Boutons d'action en bas
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.05),
                        blurRadius: 10,
                        spreadRadius: 1,
                        offset: const Offset(0, -2),
                      ),
                    ],
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            side: const BorderSide(color: AppColors.gris),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: const Text(
                            'ANNULER',
                            style: TextStyle(
                              color: AppColors.gris,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 16),
                      SizedBox(
                        // Utilisation du SafeActionButton pour le bouton de modification
                        child: SafeActionButtons.custom(
                          text: 'MODIFIER',
                          onPressed: () async => _saveModifications(),
                          color: AppColors.orange,
                          processingText: 'En cours...',
                          icon: Icons.save,
                          height: 36,
                          borderRadius: 8,
                          onError: (error) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                    'Erreur lors de la modification: $error'),
                                backgroundColor: Colors.red,
                              ),
                            );
                          },
                          onSuccess: () {
                            // Les actions de succès sont déjà incluses dans _saveModifications
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // Overlay de chargement
            if (_isSubmitting)
              Positioned.fill(
                child: Container(
                  color: Colors.black.withOpacity(0.3),
                  child: Center(
                    child: CircularProgressIndicator(color: AppColors.orange),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Fonction pour afficher le bottom sheet
void showModifierClientBottomSheet(
  BuildContext context, {
  required Client client,
  required Function(Client) onModified,
  required String magasinId,
  int? rank,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (BuildContext context) {
      return ModifierClientPhone(
        client: client,
        onModified: onModified,
        magasinId: magasinId,
        rank: rank,
      );
    },
  );
}
