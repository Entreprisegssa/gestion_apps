import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_fournisseurs.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModifierFournisseurPhone extends StatefulWidget {
  final Fournisseur fournisseur;
  final Function(Map<String, dynamic>) onModified;
  final VoidCallback onClose;

  const ModifierFournisseurPhone({
    Key? key,
    required this.fournisseur,
    required this.onModified,
    required this.onClose,
  }) : super(key: key);

  @override
  State<ModifierFournisseurPhone> createState() =>
      _ModifierFournisseurPhoneState();
}

class _ModifierFournisseurPhoneState extends State<ModifierFournisseurPhone> {
  // Contrôleurs pour les champs
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();

  // États pour le formulaire
  String? _selectedPays;
  String? _selectedImage;
  bool _isActive = true;
  bool _isSubmitting = false; // Ajout d'un état pour gérer le chargement

  // Instance de la base de données fournisseurs

   final DonneesTableau _donneesPays = DonneesTableau();
  final FournisseurService _fournisseurService =
      FournisseurService(); // Ajout du service Firebase

  @override
  void initState() {
    super.initState();
    _loadFournisseurData();
  }

  // Méthode pour charger les données du fournisseur
  void _loadFournisseurData() {
    // Initialiser les contrôleurs avec les données du fournisseur
    _nomController.text = widget.fournisseur.nomFournisseur;
    _contactController.text = widget.fournisseur.contact;

    setState(() {
      _selectedPays = widget.fournisseur.pays;
      _selectedImage = widget.fournisseur.photoUrl;
      _isActive = widget.fournisseur.isActive;
    });
  }

  @override
  void dispose() {
    _nomController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  // Fermer le bottom sheet
  void _closeBottomSheet() {
    Navigator.of(context).pop();
  }

  // Sauvegarder les modifications
  void _saveModifications() async {
    // Ajout de async
    // Vérifier que les champs requis sont remplis
    if (_nomController.text.isEmpty ||
        _contactController.text.isEmpty ||
        _selectedPays == null) {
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
      // Créer un objet fournisseur modifié avec les données du formulaire
      Map<String, dynamic> fournisseurData = {
        'idFournisseur': widget.fournisseur.idFournisseur,
        'nomFournisseur': _nomController.text,
        'contact': _contactController.text,
        'pays': _selectedPays,
        'photoUrl': _selectedImage ??
            widget.fournisseur
                .photoUrl, // Utiliser l'image existante si non modifiée
        'isActive': _isActive,
      };

      // Créer un objet Fournisseur pour la mise à jour Firebase
      Fournisseur fournisseurModifie = Fournisseur(
        idFournisseur: fournisseurData['idFournisseur'],
        nomFournisseur: fournisseurData['nomFournisseur'],
        contact: fournisseurData['contact'],
        pays: fournisseurData['pays']!,
        photoUrl: fournisseurData['photoUrl'],
        isActive: fournisseurData['isActive'],
      );

      // Mettre à jour dans Firebase
      await _fournisseurService.mettreAJourFournisseur(fournisseurModifie);

      // Appeler le callback de modification pour mettre à jour l'interface parente
      widget.onModified(fournisseurData);

      // Afficher confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fournisseur modifié avec succès'),
          backgroundColor: Colors.green,
        ),
      );

      // Fermer le bottom sheet
      _closeBottomSheet();
    } catch (e) {
      setState(() {
        _isSubmitting = false;
      });

      // Afficher un message d'erreur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la modification: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Liste des pays depuis DonneeFournisseur
    final List<String> pays = _donneesPays.pays;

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
        child: Column(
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

            // Contenu du formulaire
            Expanded(
              child: Container(
                color: AppColors.gris.withOpacity(0.1),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // // Section pour l'image du logo
                      // Center(
                      //   child: SizedBox(
                      //     width: 150,
                      //     height: 150,
                      //     child: ImageForm(
                      //       initialImage: _selectedImage,
                      //       onImageSelected: (image) {
                      //         setState(() {
                      //           _selectedImage = image;
                      //         });
                      //       },
                      //       label: 'Logo',
                      //     ),
                      //   ),
                      // ),

                      const SizedBox(height: 20),

                      // Nom du fournisseur
                      ModelChampsAvecSuffixe(
                        controller: _nomController,
                        hint: 'Nom du fournisseur',
                        prefixIcon: Icons.business,
                        onTap: () {},
                      ),

                      const SizedBox(height: 16),

                      // Contact
                      ModelChampsAvecSuffixe(
                        controller: _contactController,
                        hint: 'Contact',
                        prefixIcon: Icons.phone,
                        keyboardType: TextInputType.phone,
                        onTap: () {},
                      ),

                      const SizedBox(height: 16),

                      // Pays
                      ChampsSelectionAvecRecherche(
                        availableOptions: pays,
                        selectedOption: _selectedPays,
                        onOptionSelected: (String? value) {
                          setState(() {
                            _selectedPays = value;
                          });
                        },
                        hint: 'Sélectionner un pays',
                        searchHint: 'Rechercher un pays...',
                        dialogTitle: 'Sélectionner un pays',
                        prefixIcon: Icons.location_city,
                        showSuffixIcon: false,
                      ),

                      const SizedBox(height: 24),

                      // Statut du fournisseur (actif/inactif)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.grey.shade300),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.check_circle_outline,
                              color: AppColors.gris,
                            ),
                            const SizedBox(width: 12),
                            const Expanded(
                              child: Text(
                                'Fournisseur actif',
                                style: TextStyle(
                                  fontSize: 16,
                                  color: AppColors.gris,
                                ),
                              ),
                            ),
                            Switch(
                              value: _isActive,
                              onChanged: (value) {
                                setState(() {
                                  _isActive = value;
                                });
                              },
                              activeColor: Colors.green,
                              inactiveThumbColor: Colors.red,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            // Boutons d'action en bas
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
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
                      onPressed: _isSubmitting ? null : _closeBottomSheet,
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        side: BorderSide(
                            color: _isSubmitting
                                ? Colors.grey.shade300
                                : AppColors.gris),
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
                  Expanded(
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
      ),
    );
  }
}
