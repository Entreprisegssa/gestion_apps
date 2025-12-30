import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_client.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModifierCleinTablet extends StatefulWidget {
  final Client client;
  final Function(Client) onModified;
  final VoidCallback onClose;
  final String magasinId;
  final int? rank; // Ajoutez ce paramètre
  const ModifierCleinTablet(
      {super.key,
      required this.client,
      required this.onModified,
      required this.onClose,
      required this.magasinId,
      this.rank});

  @override
  State<ModifierCleinTablet> createState() => _ModifierCleinTabletState();
}

class _ModifierCleinTabletState extends State<ModifierCleinTablet>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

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

    // Configuration de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    // Démarrer l'animation
    _animationController.forward();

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
    _animationController.dispose();
    _nomController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      // Appeler le callback de fermeture pour enlever l'overlay
      widget.onClose();
    });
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
      _closePanel();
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

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.9,
          child: Transform.translate(
            offset: Offset(
                MediaQuery.of(context).size.width * 0.5 * _animation.value, 0),
            child: Material(
              elevation: 16,
              child: Container(
                color: Colors.white,
                child: child,
              ),
            ),
          ),
        );
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // En-tête avec titre et bouton de fermeture
          Container(
            color: AppColors.orange,
            padding: const EdgeInsets.all(16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    children: [
                      // Afficher le badge de rang si disponible
                      if (widget.rank != null && widget.rank! <= 10)
                        Container(
                          margin: const EdgeInsets.only(right: 12),
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color: _getRankColor(widget.rank!),
                            shape: BoxShape.circle,
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.2),
                                blurRadius: 4,
                                spreadRadius: 1,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Center(
                            child: Text(
                              '#${widget.rank}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      Expanded(
                        child: Text(
                          'Modifier ${widget.client.nomClient}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 18,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white),
                  onPressed: _closePanel,
                ),
              ],
            ),
          ),

          // Contenu du formulaire
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Section pour l'image
                  // Center(
                  //   child: SizedBox(
                  //     width: 180,
                  //     height: 180,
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

                  const SizedBox(height: 24),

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
                    hint: 'Téléphone (ex: 07 79 37 29 68)',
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

                  const SizedBox(height: 24),

                  // Statut du client (actif/inactif)
                  Container(
                    padding: const EdgeInsets.all(16),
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
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Statut du client',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 14,
                                  color: AppColors.gris,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                'Activer ou désactiver ce client',
                                style: TextStyle(
                                  fontSize: 12,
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

                  const SizedBox(height: 24),

                  // Titre de la section Type de client
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    color: Colors.white,
                    child: const Text(
                      'TYPE DE CLIENT',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.gris,
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Grille des types de client
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 4,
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
            padding: const EdgeInsets.all(24),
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
                    onPressed: _closePanel,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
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
                          content:
                              Text('Erreur lors de la modification: $error'),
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
    );
  }
}
