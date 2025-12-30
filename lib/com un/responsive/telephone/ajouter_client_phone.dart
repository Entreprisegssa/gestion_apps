import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AjouterClientPhone extends StatefulWidget {
  final Function onClientSaved;
  final String magasinId;

  const AjouterClientPhone({
    super.key,
    required this.onClientSaved,
    required this.magasinId,
  });

  @override
  State<AjouterClientPhone> createState() => _AjouterClientPhoneState();
}

class _AjouterClientPhoneState extends State<AjouterClientPhone> {
  // Contrôleurs pour les champs
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // États pour le formulaire
  String? _selectedVille;
  String? _selectedImage;
  String? _clientType;

  // Information magasin
  String _magasinNom = '';
  bool _loadingMagasin = true;

  // Données pour les sélections
  final DonneesTableau _donneesvilles = DonneesTableau();
  final List<String> _typesClient = [
    'Particulier',
    'Entreprise',
    'Revendeur',
    'VIP'
  ];

  // État du formulaire
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    // Charger les infos du magasin
    _chargerInfosMagasin();
  }

  // Méthode pour charger les informations du magasin
  Future<void> _chargerInfosMagasin() async {
    try {
      // Utiliser Firestore directement pour récupérer les données du magasin
      final DocumentSnapshot magasinDoc = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .get();

      if (magasinDoc.exists) {
        final data = magasinDoc.data() as Map<String, dynamic>;
        setState(() {
          _magasinNom = data['nom'] ?? '';
          _loadingMagasin = false;
        });
      } else {
        setState(() {
          _magasinNom = 'Magasin non trouvé';
          _loadingMagasin = false;
        });
      }
    } catch (e) {
      print('Erreur lors du chargement des informations du magasin: $e');
      setState(() {
        _magasinNom = 'Erreur de chargement';
        _loadingMagasin = false;
      });
    }
  }

  @override
  void dispose() {
    _nomController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  // Enregistrer un nouveau client
  void _saveClient() async {
    // Vérifier que les champs requis sont remplis
    if (_nomController.text.isEmpty ||
        _phoneController.text.isEmpty ||
        _selectedVille == null) {
      _showErrorMessage('Veuillez remplir tous les champs obligatoires');
      return;
    }

    // Vérifier que le type de client est sélectionné
    if (_clientType == null) {
      _showErrorMessage('Veuillez sélectionner un type de client');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Préparer les données du client
      final clientData = {
        'nomClient': _nomController.text,
        'contact': _phoneController.text,
        'ville': _selectedVille!,
        'adresse': '',
        'isActive': true,
        'photoUrl': _selectedImage ?? '',
        'fidelise': false,
        'estCredit': false,
        'limiteCredit': 0,
        'typeClient': _clientType,
        'note': '',
        'idMagasin': widget.magasinId,
        'nomMagasin': _magasinNom,
        'dateCreation': DateTime.now(),
        'nombreAchats': 0,
        'montantTotalAchats': 0.0,
      };

      // Ajouter directement à Firestore
      final docRef = await FirebaseFirestore.instance
          .collection('magasins')
          .doc(widget.magasinId)
          .collection('clients')
          .add(clientData);

      final String clientId = docRef.id;

      // Afficher un message de succès
      _showSuccessMessage('Client enregistré avec succès');

      // Appeler la fonction de callback avec les données complètes
      final fullClientData = {
        ...clientData,
        'idClient': clientId,
      };
      widget.onClientSaved(fullClientData);

      // Fermer le bottom sheet
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      _showErrorMessage('Erreur lors de l\'enregistrement du client: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  // Affiche un message d'erreur
  void _showErrorMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        duration: const Duration(seconds: 4),
      ),
    );
  }

  // Affiche un message de succès
  void _showSuccessMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Liste des villes depuis DonneeTableau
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

                // En-tête avec titre
                Container(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'ENREGISTRER UN CLIENT',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Color.fromARGB(255, 91, 90, 90),
                        ),
                      ),

                      // Badge du magasin si le nom est chargé
                      if (!_loadingMagasin && _magasinNom.isNotEmpty)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.vert.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(
                                color: AppColors.vert.withOpacity(0.3)),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.store,
                                size: 12,
                                color: AppColors.vert,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                _magasinNom,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: AppColors.vert,
                                ),
                              ),
                            ],
                          ),
                        ),
                    ],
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
                        // Section pour l'image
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
                          hint: 'Téléphone (ex: 07 79 37 29 68)',
                          prefixIcon: Icons.phone,
                          keyboardType: TextInputType.phone,
                          onTap: () {},
                        ),

                        const SizedBox(height: 16),

                        // Sélection de la ville avec recherche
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

                        // Titre section type de client
                        const Text(
                          'Type de client',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.gris,
                          ),
                        ),

                        const SizedBox(height: 12),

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

                        const SizedBox(height: 32),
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
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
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
                          text: 'ENREGISTRER',
                          onPressed: () async => _saveClient(),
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
            if (_isLoading)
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
