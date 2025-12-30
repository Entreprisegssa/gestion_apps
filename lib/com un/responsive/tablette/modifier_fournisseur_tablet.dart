import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/class_et_parametre.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/firebasedata/service_fournisseurs.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/model_bouton.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';

class ModifierFournisseurTablet extends StatefulWidget {
  final Fournisseur fournisseur;
  final Function(Fournisseur) onModified;
  final VoidCallback onClose;

  const ModifierFournisseurTablet(
      {super.key,
      required this.fournisseur,
      required this.onModified,
      required this.onClose});

  @override
  State<ModifierFournisseurTablet> createState() =>
      _ModifierFournisseurTabletState();
}

class _ModifierFournisseurTabletState extends State<ModifierFournisseurTablet>
    with TickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

  // Contrôleurs pour les champs
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();

  // États pour le formulaire
  String? _selectedPays;
  bool _isActive = true;
  bool _isSubmitting = false;
  String? _selectedImage;

  // Instance du service fournisseur
  final FournisseurService _fournisseurService = FournisseurService();
  final DonneesTableau _donneesPays = DonneesTableau();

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

    // Charger les données du fournisseur
    _loadFournisseurData();
  }

  // Méthode pour charger les données du fournisseur
  void _loadFournisseurData() {
    // Initialiser les contrôleurs avec les données du fournisseur
    _nomController.text = widget.fournisseur.nomFournisseur;
    _contactController.text = widget.fournisseur.contact;

    setState(() {
      _selectedPays = widget.fournisseur.pays;
      _isActive = widget.fournisseur.isActive;
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    _nomController.dispose();
    _contactController.dispose();
    super.dispose();
  }

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      widget.onClose();
    });
  }

  // Sauvegarder les modifications
  Future<void> _saveModifications() async {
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
      final Fournisseur fournisseurModifie = Fournisseur(
        idFournisseur: widget.fournisseur.idFournisseur,
        nomFournisseur: _nomController.text,
        contact: _contactController.text,
        pays: _selectedPays!,
        photoUrl: '', // Garder vide pour le moment (pas de Storage)
        isActive: _isActive,
      );

      // Mettre à jour le fournisseur dans Firestore
      await _fournisseurService.mettreAJourFournisseur(fournisseurModifie);

      // Appeler le callback de modification
      widget.onModified(fournisseurModifie);

      // Afficher confirmation
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Fournisseur modifié avec succès'),
          backgroundColor: Colors.green,
        ),
      );

      // Fermer le panneau
      _closePanel();
    } catch (e) {
      // Gérer l'erreur
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la mise à jour : $e'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _isSubmitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Liste des pays
    final List<String> pays = _donneesPays.pays;

    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.8,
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
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.gris.withOpacity(0.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête avec titre et bouton de fermeture
            Container(
              color: AppColors.vert.withOpacity(0.8),
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      'Modifier le fournisseur ${widget.fournisseur.nomFournisseur}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 18,
                      ),
                      overflow: TextOverflow.ellipsis,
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
                    // SizedBox(
                    //   width: 180,
                    //   height: 180,
                    //   child: ImageForm(
                    //     initialImage: _selectedImage,
                    //     onImageSelected: (image) {
                    //       setState(() {
                    //         _selectedImage = image;
                    //       });
                    //     },
                    //     label: 'Logo',
                    //   ),
                    // ),

                    const SizedBox(height: 24),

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
                      onPressed: _isSubmitting ? null : _closePanel,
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
                  SizedBox(
                    height: 40,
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
