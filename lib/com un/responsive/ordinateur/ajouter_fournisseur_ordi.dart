import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';

class FormulaireAjoutFournisseur extends StatefulWidget {
  final Function(Map<String, dynamic>) onFournisseurSaved;

  const FormulaireAjoutFournisseur({
    super.key,
    required this.onFournisseurSaved,
  });

  @override
  State<FormulaireAjoutFournisseur> createState() =>
      _FormulaireAjoutFournisseurState();
}

class _FormulaireAjoutFournisseurState
    extends State<FormulaireAjoutFournisseur> {
  // Contrôleurs pour les champs
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // États pour le formulaire
  String? _selectedPays;
  String? _selectedImage;
  bool _isSubmitting = false;



  // Instance pour la base de données des pays
  final DonneesTableau _donneesPays = DonneesTableau();

  @override
  void dispose() {
    _nomController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Liste des pays
    final List<String> pays = _donneesPays.pays;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Titre du formulaire
          const Text(
            'ENREGISTRER UN FOURNISSEUR',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Color.fromARGB(255, 91, 90, 90),
            ),
          ),

          const SizedBox(height: 25),

          // Photo et champs d'information
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // // Colonne de gauche avec l'icône
              // Column(
              //   mainAxisSize: MainAxisSize.min,
              //   children: [
              //     // Logo du fournisseur
              //     Center(
              //       child: SizedBox(
              //         width: 180,
              //         height: 180,
              //         child: ImageForm(
              //           initialImage: _selectedImage,
              //           onImageSelected: (image) {
              //             setState(() {
              //               _selectedImage = image;
              //             });
              //           },
              //           label: 'Logo',
              //         ),
              //       ),
              //     ),
              //   ],
              // ),
              // const SizedBox(width: 20),

              // Note sur l'image

              // Colonne de droite avec les champs
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Nom du fournisseur
                    ModelChampsAvecSuffixe(
                      controller: _nomController,
                      hint: 'Exemple : TECHNOLOGIES SARL',
                      prefixIcon: Icons.business,
                      onTap: () {},
                    ),

                    const SizedBox(height: 16),

                    // Téléphone
                    ModelChampsAvecSuffixe(
                      controller: _phoneController,
                      hint: '+225 07 79 37 29 68',
                      prefixIcon: Icons.phone,
                      keyboardType: TextInputType.phone,
                      onTap: () {},
                    ),

                    const SizedBox(height: 16),

                    // Sélection du pays

                    ChampsSelectionAvecRecherche(
                      availableOptions: pays, // Liste des produits
                      selectedOption: _selectedPays, // Produit sélectionné
                      onOptionSelected: (String? value) {
                        setState(() {
                          _selectedPays = value;
                        });
                      },
                      hint: 'Sélectionner le pays du fournisseur',
                      searchHint: 'Rechercher un pays...',
                      dialogTitle: 'Sélectionner un pays',
                      prefixIcon: Icons.location_city,
                      showSuffixIcon: false,
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 60),

          // Bouton d'enregistrement en bas
          SizedBox(
            height: 40,
            width: double.infinity,
            // Utilisation du SafeActionButton pour le bouton de modification
            child: SafeActionButtons.custom(
              text: 'ENREGISTRER',
              onPressed: () async => _saveFournisseur(),
              color: AppColors.orange,
              processingText: 'En cours...',
              icon: Icons.save,
              height: 36,
              borderRadius: 8,
              onError: (error) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Erreur lors de la modification: $error'),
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
    );
  }

  // Méthode pour ajouter un nouveau pays
  Future<void> _showAddCountryDialog(BuildContext context) async {
    final TextEditingController controller = TextEditingController();

    return showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text(
          'Ajouter un pays',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        content: TextField(
          controller: controller,
          decoration: InputDecoration(
            hintText: 'Nom du pays',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 14,
            ),
          ),
          autofocus: true,
        ),
        actions: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context);
                },
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  backgroundColor: Colors.black,
                ),
                child: const Text(
                  'Annuler',
                  style: TextStyle(color: AppColors.blanc),
                ),
              ),
              ElevatedButton(
                onPressed: () {
                  if (controller.text.isNotEmpty) {
                    setState(() {
                      _selectedPays = controller.text;
                    });
                    Navigator.pop(context);
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.orange,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                ),
                child: const Text(
                  'Ajouter',
                  style: TextStyle(color: Colors.white),
                ),
              ),
            ],
          ),
        ],
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }

  // Enregistrer un nouveau fournisseur
  void _saveFournisseur() {
    // Vérifier que les champs requis sont remplis
    if (_nomController.text.isEmpty ||
        _phoneController.text.isEmpty ||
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
      // Créer un objet fournisseur avec les données du formulaire
      Map<String, dynamic> fournisseurData = {
        'nom': _nomController.text,
        'contact': _phoneController.text,
        'pays': _selectedPays,
        'photoUrl': '', // Champ vide pour l'instant (pas de Storage)
      };

      // Appeler la fonction de callback pour signaler qu'un fournisseur a été enregistré
      widget.onFournisseurSaved(fournisseurData);

      // Réinitialiser le formulaire après la soumission réussie
      _resetForm();
    } catch (e) {
      // Gérer les erreurs
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'enregistrement: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      // Réinitialiser l'état de soumission
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  // Réinitialiser le formulaire
  void _resetForm() {
    _nomController.clear();
    _phoneController.clear();
    setState(() {
      _selectedPays = null;
    });
  }
}
