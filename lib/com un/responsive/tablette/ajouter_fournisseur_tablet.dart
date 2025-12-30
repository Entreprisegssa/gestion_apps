import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';

class AjouterFournisseurTablet extends StatefulWidget {
  final Function(Map<String, dynamic>)? onFournisseurAdded;

  const AjouterFournisseurTablet({
    Key? key,
    this.onFournisseurAdded,
  }) : super(key: key);

  @override
  State<AjouterFournisseurTablet> createState() =>
      _AjouterFournisseurTabletState();
}

class _AjouterFournisseurTabletState extends State<AjouterFournisseurTablet> {
  // Contrôleurs pour les champs
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // États pour le formulaire
  String? _selectedPays;
  bool _isSubmitting = false;
  String? _selectedImage;

  // Instance de la base de données
  final DonneesTableau _donneesPays = DonneesTableau();

  @override
  void dispose() {
    _nomController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Liste des pays depuis DonneeFournisseur
    final List<String> pays = _donneesPays.pays;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Ajouter un Fournisseur',
          style: TextStyle(color: Colors.black87),
        ),
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 800),
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.04),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.09),
                  spreadRadius: 5,
                  blurRadius: 2,
                  offset: const Offset(0, 0),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
        

                const SizedBox(height: 32),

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

                const SizedBox(height: 32),

                // Boutons d'action
                Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.grey[200],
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
                    // Bouton d'enregistrement en bas
                    Expanded(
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
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _saveFournisseur() async {
    // Empêcher les clics multiples pendant l'enregistrement
    if (_isSubmitting) return;

    // Vérification des champs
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

    setState(() => _isSubmitting = true);

    try {
      final fournisseurId = 'f${DateTime.now().millisecondsSinceEpoch}';

      // Création de l'objet fournisseur
      final nouveauFournisseur = Fournisseur(
        idFournisseur: fournisseurId,
        nomFournisseur: _nomController.text,
        contact: _phoneController.text,
        pays: _selectedPays!,
        photoUrl: 'assets/images/default_supplier.png',
        isActive: true,
      );

      // Préparation des données pour le callback
      final fournisseurData = {
        'idFournisseur': fournisseurId,
        'nom': _nomController.text,
        'contact': _phoneController.text,
        'pays': _selectedPays,
        'photoUrl': _selectedImage ?? 'assets/images/default_supplier.png',
        'isActive': true,
      };

      // Appel du callback SI il existe
      widget.onFournisseurAdded?.call(fournisseurData);

      // Capture le contexte et le succès AVANT la fermeture de l'écran
      final scaffoldContext = ScaffoldMessenger.of(context);
      final successMessage = const SnackBar(
        content: Text('Fournisseur enregistré avec succès'),
        backgroundColor: Colors.green,
      );

      // Fermeture de l'écran AVANT d'afficher le SnackBar
      Navigator.pop(context, fournisseurData);

      // Affiche le message après la fermeture
      scaffoldContext.showSnackBar(successMessage);
    } catch (e) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de l\'enregistrement: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }
}
