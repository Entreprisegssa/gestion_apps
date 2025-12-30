import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/functions/get_image.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';
import 'package:gestion_apps/variable/couleur.dart';


class AjouterEntrepriseYediePhone extends StatefulWidget {
  final Function? onEntrepriseSaved;
  final Map<String, dynamic>? entrepriseAModifier;
  final VoidCallback? onSheetOpen;
  final VoidCallback? onSheetClose;

  const AjouterEntrepriseYediePhone({
    super.key,
    this.onEntrepriseSaved,
    this.entrepriseAModifier,
    this.onSheetOpen,
    this.onSheetClose,
  });

  @override
  State<AjouterEntrepriseYediePhone> createState() =>
      _AjouterEntrepriseYediePhoneState();
}

class _AjouterEntrepriseYediePhoneState
    extends State<AjouterEntrepriseYediePhone> {
  // ===== CONTRÔLEURS =====
  final TextEditingController _nomEntrepriseController =
      TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _adresseController = TextEditingController();
  final TextEditingController _villeController = TextEditingController();
  final TextEditingController _codePostalController = TextEditingController();
  final TextEditingController _telephoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _siteWebController = TextEditingController();

  // Contact principal
  final TextEditingController _nomContactController = TextEditingController();
  final TextEditingController _prenomContactController =
      TextEditingController();
  final TextEditingController _fonctionContactController =
      TextEditingController();
  final TextEditingController _telephoneContactController =
      TextEditingController();
  final TextEditingController _emailContactController = TextEditingController();

  // Informations légales
  final TextEditingController _numeroRegistreCommerceController =
      TextEditingController();
  final TextEditingController _numeroIdentificationFiscaleController =
      TextEditingController();
  final TextEditingController _numeroTVAController = TextEditingController();

  // Stockage et contrat
  final TextEditingController _tarifStockageController =
      TextEditingController();
  final TextEditingController _espaceAlloueController = TextEditingController();
  final TextEditingController _zoneStockageController = TextEditingController();
  final TextEditingController _conditionsSpecialesController =
      TextEditingController();
  final TextEditingController _commentairesController = TextEditingController();

  // ===== SERVICES =====
  final FirebaseHelper _firebaseHelper = FirebaseHelper();
  final ImageHandler _imageHandler = ImageHandler();
  final DonneesTableau _donneesTableau = DonneesTableau();

  // ===== VARIABLES D'ÉTAT =====
  String? _selectedLogo;
  String? _selectedSecteurActivite;
  String? _selectedTypeEntreprise;
  String? _selectedPays;
  String? _selectedTypeContrat;
  String? _selectedUniteFacturation;
  String? _selectedModalitePaiement;
  DateTime? _dateDebutContrat;
  DateTime? _dateFinContrat;

  bool _isSubmitting = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
  bool _estModeModification = false;
  bool _isActif = true;
  bool _facturationActive = true;

  // Besoins spéciaux
  bool _necessiteTemperatureControlee = false;
  bool _necessiteSecuriteRenforcee = false;
  bool _produitsDangereux = false;
  bool _necessiteManutentionSpeciale = false;

  List<String> _servicesDemandes = [];

  @override
  void initState() {
    super.initState();
    print('📱 BottomSheet entreprise - initState()');
    _initialiserFormulaire();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onSheetOpen != null) {
        widget.onSheetOpen!();
      }
    });
  }

  void _initialiserFormulaire() {
    if (widget.entrepriseAModifier != null) {
      print(
          '📱 Mode modification pour: ${widget.entrepriseAModifier!['nomEntreprise']}');
      _estModeModification = true;
      final entreprise = widget.entrepriseAModifier!;

      // Informations principales
      _nomEntrepriseController.text = entreprise['nomEntreprise'] ?? '';
      _descriptionController.text = entreprise['description'] ?? '';
      _selectedSecteurActivite = entreprise['secteurActivite'];
      _selectedTypeEntreprise = entreprise['typeEntreprise'];
      _selectedLogo = entreprise['logoUrl'];

      // Localisation
      _adresseController.text = entreprise['adresse'] ?? '';
      _villeController.text = entreprise['ville'] ?? '';
      _codePostalController.text = entreprise['codePostal'] ?? '';
      _selectedPays = entreprise['pays'];

      // Contact
      _telephoneController.text = entreprise['telephone'] ?? '';
      _emailController.text = entreprise['email'] ?? '';
      _siteWebController.text = entreprise['siteWeb'] ?? '';

      // Contact principal
      _nomContactController.text = entreprise['nomContact'] ?? '';
      _prenomContactController.text = entreprise['prenomContact'] ?? '';
      _fonctionContactController.text = entreprise['fonctionContact'] ?? '';
      _telephoneContactController.text = entreprise['telephoneContact'] ?? '';
      _emailContactController.text = entreprise['emailContact'] ?? '';

      // Informations légales
      _numeroRegistreCommerceController.text =
          entreprise['numeroRegistreCommerce'] ?? '';
      _numeroIdentificationFiscaleController.text =
          entreprise['numeroIdentificationFiscale'] ?? '';
      _numeroTVAController.text = entreprise['numeroTVA'] ?? '';

      // Contrat et stockage
      _selectedTypeContrat = entreprise['typeContrat'];
      _dateDebutContrat = entreprise['dateDebutContrat'] != null
          ? DateTime.fromMillisecondsSinceEpoch(entreprise['dateDebutContrat'])
          : null;
      _dateFinContrat = entreprise['dateFinContrat'] != null
          ? DateTime.fromMillisecondsSinceEpoch(entreprise['dateFinContrat'])
          : null;
      _tarifStockageController.text =
          entreprise['tarifStockage']?.toString() ?? '';
      _selectedUniteFacturation = entreprise['uniteFacturation'];
      _espaceAlloueController.text =
          entreprise['espaceAlloue']?.toString() ?? '';
      _zoneStockageController.text = entreprise['zoneStockage'] ?? '';
      _selectedModalitePaiement = entreprise['modalitePaiement'];

      // Besoins spéciaux
      _necessiteTemperatureControlee =
          entreprise['necessiteTemperatureControlee'] ?? false;
      _necessiteSecuriteRenforcee =
          entreprise['necessiteSecuriteRenforcee'] ?? false;
      _produitsDangereux = entreprise['produitsDangereux'] ?? false;
      _necessiteManutentionSpeciale =
          entreprise['necessiteManutentionSpeciale'] ?? false;

      // Services et configuration
      _servicesDemandes =
          List<String>.from(entreprise['servicesDemandes'] ?? []);
      _conditionsSpecialesController.text =
          entreprise['conditionsSpeciales'] ?? '';
      _commentairesController.text = entreprise['commentaires'] ?? '';
      _isActif = entreprise['isActif'] ?? true;
      _facturationActive = entreprise['facturationActive'] ?? true;
    } else {
      print('📱 Mode création');
    }
  }

  @override
  void dispose() {
    _nomEntrepriseController.dispose();
    _descriptionController.dispose();
    _adresseController.dispose();
    _villeController.dispose();
    _codePostalController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _siteWebController.dispose();
    _nomContactController.dispose();
    _prenomContactController.dispose();
    _fonctionContactController.dispose();
    _telephoneContactController.dispose();
    _emailContactController.dispose();
    _numeroRegistreCommerceController.dispose();
    _numeroIdentificationFiscaleController.dispose();
    _numeroTVAController.dispose();
    _tarifStockageController.dispose();
    _espaceAlloueController.dispose();
    _zoneStockageController.dispose();
    _conditionsSpecialesController.dispose();
    _commentairesController.dispose();
    super.dispose();
  }

  // ===== FERMETURE =====
  void _fermerBottomSheet() {
    if (widget.onSheetClose != null) {
      widget.onSheetClose!();
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  // ===== VALIDATION =====
  bool _validateForm() {
    if (_nomEntrepriseController.text.trim().isEmpty) {
      _showErrorMessage('Veuillez entrer un nom d\'entreprise');
      return false;
    }
    if (_selectedSecteurActivite == null) {
      _showErrorMessage('Veuillez sélectionner un secteur d\'activité');
      return false;
    }
    if (_telephoneController.text.trim().isEmpty &&
        _emailController.text.trim().isEmpty) {
      _showErrorMessage(
          'Veuillez entrer au moins un moyen de contact (téléphone ou email)');
      return false;
    }
    return true;
  }

  // ===== ACCÈS AUX DONNÉES =====
  List<String> get _secteursActivite => _donneesTableau.secteursActivite;
  List<String> get _typesEntreprise => _donneesTableau.typesEntreprise;
  List<String> get _pays => _donneesTableau.pays;
  List<String> get _typesContrat => _donneesTableau.typesContrat;
  List<String> get _unitesFacturation => _donneesTableau.unitesFacturation;
  List<String> get _modalitesPaiement => _donneesTableau.modalitesPaiement;
  List<String> get _servicesDisponibles => _donneesTableau.servicesDisponibles;

  // ===== GESTION D'IMAGE =====
  Future<String> _processImageUploadOptimized(
    String selectedImage,
    String entrepriseName,
    String storageFolder,
  ) async {
    if (selectedImage.startsWith('http')) return selectedImage;

    try {
      File? imageFile;
      if (selectedImage.startsWith('data:image/') ||
          selectedImage.startsWith('/9j/')) {
        imageFile = await ImageCompressor.compressAndGetFile(
          selectedImage,
          'entreprise_${DateTime.now().millisecondsSinceEpoch}.jpg',
        );
        return await uploadEntrepriseImage(
            imageFile.path, entrepriseName, storageFolder);
      } else if (!selectedImage.startsWith('http')) {
        return await uploadEntrepriseImage(
            selectedImage, entrepriseName, storageFolder);
      }
    } catch (e) {
      print("❌ Erreur traitement image: $e");
      rethrow;
    }
    return '';
  }

  Future<String> uploadEntrepriseImage(
    String imagePath,
    String entrepriseName,
    String storageFolder,
  ) async {
    try {
      File imageFile = File(imagePath);
      if (!await imageFile.exists()) {
        throw Exception('Le fichier image n\'existe pas: $imagePath');
      }

      int fileSize = await imageFile.length();
      if (fileSize == 0) {
        throw Exception('Le fichier image est vide');
      }

      String sanitizedEntrepriseName = entrepriseName
          .replaceAll(RegExp(r'[^\w\s]+'), '')
          .replaceAll(' ', '_')
          .toLowerCase();

      String fileName =
          'entreprise_${sanitizedEntrepriseName}_${DateTime.now().millisecondsSinceEpoch}.jpg';

      Reference storageReference =
          FirebaseStorage.instance.ref().child(storageFolder).child(fileName);

      SettableMetadata metadata = SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'uploadedBy': 'entreprise_creation_form_phone',
          'entrepriseName': entrepriseName,
          'entrepriseType': 'yedie_entreprise',
        },
      );

      TaskSnapshot uploadTask =
          await storageReference.putFile(imageFile, metadata);
      String downloadUrl = await uploadTask.ref.getDownloadURL();
      print("✅ Logo uploadé avec succès: $downloadUrl");

      return downloadUrl;
    } catch (e) {
      print("❌ Erreur lors de l'upload sur Firebase Storage: $e");
      throw Exception('Erreur lors de l\'upload du logo: $e');
    }
  }

  // ===== CRÉATION DES SOUS-COLLECTIONS =====
  Future<void> _createSousCollections(String entrepriseId) async {
    try {
      await _firebaseHelper.addDocument(
        collectionPath: 'entreprises_yedie/$entrepriseId/produits_stockes',
        data: {
          'initialized': true,
          'dateCreation': Timestamp.now(),
          'description': 'Collection des produits stockés par cette entreprise',
        },
      );

      await _firebaseHelper.addDocument(
        collectionPath: 'entreprises_yedie/$entrepriseId/entrees',
        data: {
          'initialized': true,
          'dateCreation': Timestamp.now(),
          'description': 'Collection des entrées de stock de cette entreprise',
        },
      );

      await _firebaseHelper.addDocument(
        collectionPath: 'entreprises_yedie/$entrepriseId/sorties',
        data: {
          'initialized': true,
          'dateCreation': Timestamp.now(),
          'description': 'Collection des sorties de stock de cette entreprise',
        },
      );

      await _firebaseHelper.addDocument(
        collectionPath: 'entreprises_yedie/$entrepriseId/ajustements',
        data: {
          'initialized': true,
          'dateCreation': Timestamp.now(),
          'description':
              'Collection des ajustements de stock de cette entreprise',
        },
      );

      print(
          "✅ Sous-collections créées avec succès pour l'entreprise $entrepriseId");
    } catch (e) {
      print("❌ Erreur lors de la création des sous-collections: $e");
      throw Exception('Erreur lors de la création des sous-collections: $e');
    }
  }

  // ===== SAUVEGARDE PRINCIPALE =====
  Future<void> _saveEntreprise() async {
    print('📱 Début de la sauvegarde...');

    if (!_validateForm()) return;

    setState(() {
      _isSubmitting = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      _updateProgress('Préparation des données...', 0.1);

      String? logoUrl;
      if (_selectedLogo != null && _selectedLogo!.isNotEmpty) {
        _updateProgress('Upload du logo...', 0.3);
        logoUrl = await _processImageUploadOptimized(
          _selectedLogo!,
          _nomEntrepriseController.text.trim(),
          'entreprises_yedie',
        );
      }

      _updateProgress('Création de l\'entreprise...', 0.6);

      final Map<String, dynamic> entrepriseData = {
        'nomEntreprise': _nomEntrepriseController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'logoUrl': logoUrl,
        'secteurActivite': _selectedSecteurActivite,
        'typeEntreprise': _selectedTypeEntreprise,
        'adresse': _adresseController.text.trim().isEmpty
            ? null
            : _adresseController.text.trim(),
        'ville': _villeController.text.trim().isEmpty
            ? null
            : _villeController.text.trim(),
        'codePostal': _codePostalController.text.trim().isEmpty
            ? null
            : _codePostalController.text.trim(),
        'pays': _selectedPays,
        'telephone': _telephoneController.text.trim().isEmpty
            ? null
            : _telephoneController.text.trim(),
        'email': _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        'siteWeb': _siteWebController.text.trim().isEmpty
            ? null
            : _siteWebController.text.trim(),
        'nomContact': _nomContactController.text.trim().isEmpty
            ? null
            : _nomContactController.text.trim(),
        'prenomContact': _prenomContactController.text.trim().isEmpty
            ? null
            : _prenomContactController.text.trim(),
        'fonctionContact': _fonctionContactController.text.trim().isEmpty
            ? null
            : _fonctionContactController.text.trim(),
        'telephoneContact': _telephoneContactController.text.trim().isEmpty
            ? null
            : _telephoneContactController.text.trim(),
        'emailContact': _emailContactController.text.trim().isEmpty
            ? null
            : _emailContactController.text.trim(),
        'numeroRegistreCommerce':
            _numeroRegistreCommerceController.text.trim().isEmpty
                ? null
                : _numeroRegistreCommerceController.text.trim(),
        'numeroIdentificationFiscale':
            _numeroIdentificationFiscaleController.text.trim().isEmpty
                ? null
                : _numeroIdentificationFiscaleController.text.trim(),
        'numeroTVA': _numeroTVAController.text.trim().isEmpty
            ? null
            : _numeroTVAController.text.trim(),
        'typeContrat': _selectedTypeContrat,
        'dateDebutContrat': _dateDebutContrat?.millisecondsSinceEpoch,
        'dateFinContrat': _dateFinContrat?.millisecondsSinceEpoch,
        'tarifStockage': _tarifStockageController.text.trim().isEmpty
            ? null
            : num.tryParse(_tarifStockageController.text.trim()),
        'uniteFacturation': _selectedUniteFacturation ?? 'm²',
        'espaceAlloue': _espaceAlloueController.text.trim().isEmpty
            ? null
            : num.tryParse(_espaceAlloueController.text.trim()),
        'espaceUtilise': 0,
        'zoneStockage': _zoneStockageController.text.trim().isEmpty
            ? null
            : _zoneStockageController.text.trim(),
        'modalitePaiement': _selectedModalitePaiement,
        'necessiteTemperatureControlee': _necessiteTemperatureControlee,
        'necessiteSecuriteRenforcee': _necessiteSecuriteRenforcee,
        'produitsDangereux': _produitsDangereux,
        'necessiteManutentionSpeciale': _necessiteManutentionSpeciale,
        'servicesDemandes': _servicesDemandes,
        'conditionsSpeciales':
            _conditionsSpecialesController.text.trim().isEmpty
                ? null
                : _conditionsSpecialesController.text.trim(),
        'commentaires': _commentairesController.text.trim().isEmpty
            ? null
            : _commentairesController.text.trim(),
        'isActif': _isActif,
        'facturationActive': _facturationActive,
        'soldeDu': 0,
        'produitsStockes': [],
        'nombreProduits': 0,
        'categoriesProduits': [],
        'dateCreation': Timestamp.now(),
        'lastModified': Timestamp.now(),
        'creePar': 'admin',
        'creeParId': 'admin_id',
      };

      print('📱 Données à sauvegarder: $entrepriseData');

      _updateProgress(
          _estModeModification ? 'Modification...' : 'Création...', 0.8);

      String? entrepriseId;
      if (_estModeModification) {
        print('📱 Mise à jour de l\'entreprise...');
        await _firebaseHelper.updateDocument(
          collectionPath: 'entreprises_yedie',
          documentId: widget.entrepriseAModifier!['idEntreprise'],
          data: entrepriseData,
          merge: true,
        );
        entrepriseId = widget.entrepriseAModifier!['idEntreprise'];
        print('✅ Entreprise mise à jour avec succès');
      } else {
        print('📱 Création de l\'entreprise...');
        final docRef = await _firebaseHelper.addDocument(
          collectionPath: 'entreprises_yedie',
          data: entrepriseData,
        );
        entrepriseId = docRef;

        await _firebaseHelper.updateDocument(
          collectionPath: 'entreprises_yedie',
          documentId: entrepriseId,
          data: {'idEntreprise': entrepriseId},
          merge: true,
        );
        print('✅ Entreprise créée avec succès');
      }

      if (!_estModeModification && entrepriseId != null) {
        _updateProgress('Création des sous-collections...', 0.9);
        await _createSousCollections(entrepriseId);
      }

      _updateProgress('Finalisation...', 1.0);

      if (widget.onEntrepriseSaved != null) {
        widget.onEntrepriseSaved!();
      }

      _showSuccessMessage(_estModeModification
          ? 'Entreprise modifiée avec succès'
          : 'Entreprise créée avec succès');

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerBottomSheet();
        }
      });
    } catch (e) {
      print('❌ Erreur lors de la sauvegarde: $e');
      _showErrorMessage('Erreur: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _progressValue = 0.0;
          _progressMessage = '';
        });
      }
    }
  }

  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  // ===== MESSAGES =====
  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(message, style: const TextStyle(fontSize: 14))),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  }

  void _showSuccessMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.check_circle, color: Colors.white, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(message, style: const TextStyle(fontSize: 14))),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 2),
        ),
      );
    }
  }

  // ===== WIDGETS DE SÉLECTION MOBILE =====
  Widget _buildMobileSelectionPays() {
    return ChampsSelectionAvecRecherche(
      availableOptions: _pays,
      selectedOption: _selectedPays,
      onOptionSelected: (String? value) {
        setState(() {
          _selectedPays = value;
        });
      },
      hint: 'Sélectionner le pays',
      searchHint: 'Rechercher un pays...',
      dialogTitle: 'Sélectionner un pays',
      prefixIcon: Icons.flag,
      showSuffixIcon: false,
    );
  }

  Widget _buildMobileSelectionSecteurActivite() {
    return ChampsSelectionAvecRecherche(
      availableOptions: _secteursActivite,
      selectedOption: _selectedSecteurActivite,
      onOptionSelected: (String? value) {
        setState(() {
          _selectedSecteurActivite = value;
        });
      },
      hint: 'Sélectionner le secteur d\'activité',
      searchHint: 'Rechercher un secteur...',
      dialogTitle: 'Sélectionner un secteur d\'activité',
      prefixIcon: Icons.business_center,
      showSuffixIcon: false,
    );
  }

  Widget _buildMobileSelectionTypeEntreprise() {
    return ChampsSelectionSinguliere(
      availableUnits: _typesEntreprise,
      selectedUnit: _selectedTypeEntreprise,
      onUnitSelected: (unit) {
        setState(() {
          _selectedTypeEntreprise = unit;
        });
      },
      hint: 'Type d\'entreprise',
      prefixIcon: Icons.corporate_fare,
      showSuffixIcon: false,
      onAddNewUnit: () {},
    );
  }

  Widget _buildMobileSelectionTypeContrat() {
    return ChampsSelectionSinguliere(
      availableUnits: _typesContrat,
      selectedUnit: _selectedTypeContrat,
      onUnitSelected: (unit) {
        setState(() {
          _selectedTypeContrat = unit;
        });
      },
      hint: 'Type de contrat',
      prefixIcon: Icons.description,
      showSuffixIcon: false,
      onAddNewUnit: () {},
    );
  }

  Widget _buildMobileSelectionUniteFacturation() {
    return ChampsSelectionSinguliere(
      availableUnits: _unitesFacturation,
      selectedUnit: _selectedUniteFacturation,
      onUnitSelected: (unit) {
        setState(() {
          _selectedUniteFacturation = unit;
        });
      },
      hint: 'Unité de facturation',
      prefixIcon: Icons.calculate,
      showSuffixIcon: false,
      onAddNewUnit: () {},
    );
  }

  Widget _buildMobileSelectionModalitePaiement() {
    return ChampsSelectionSinguliere(
      availableUnits: _modalitesPaiement,
      selectedUnit: _selectedModalitePaiement,
      onUnitSelected: (unit) {
        setState(() {
          _selectedModalitePaiement = unit;
        });
      },
      hint: 'Modalité de paiement',
      prefixIcon: Icons.payment,
      showSuffixIcon: false,
      onAddNewUnit: () {},
    );
  }

  // ===== SECTION MOBILE OPTIMISÉE =====
  Widget _buildMobileSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Color? backgroundColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: backgroundColor ?? Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header de section
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  AppColors.orange.withOpacity(0.08),
                  AppColors.orange.withOpacity(0.12),
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
          // Contenu
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // ===== DATE PICKER MOBILE =====
  Widget _buildMobileDatePicker({
    required String label,
    required DateTime? selectedDate,
    required Function(DateTime?) onDateSelected,
    required IconData icon,
  }) {
    return InkWell(
      onTap: () async {
        final DateTime? picked = await showDatePicker(
          context: context,
          initialDate: selectedDate ?? DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          builder: (context, child) {
            return Theme(
              data: Theme.of(context).copyWith(
                colorScheme: ColorScheme.light(
                  primary: AppColors.orange,
                  onPrimary: Colors.white,
                  surface: Colors.white,
                  onSurface: Colors.black,
                ),
              ),
              child: child!,
            );
          },
        );
        if (picked != null) {
          onDateSelected(picked);
        }
      },
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.orange, size: 18),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    selectedDate != null
                        ? '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}'
                        : 'Sélectionner une date',
                    style: TextStyle(
                      fontSize: 13,
                      color: selectedDate != null
                          ? Colors.black87
                          : Colors.grey.shade500,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.calendar_today, color: Colors.grey.shade400, size: 16),
          ],
        ),
      ),
    );
  }

  // ===== BESOINS SPÉCIAUX MOBILE =====
  Widget _buildMobileBesoinsSpeciaux() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.warning_amber, color: AppColors.orange, size: 18),
            const SizedBox(width: 6),
            const Text(
              'Besoins spéciaux de stockage',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildMobileSwitchTile(
          title: 'Température contrôlée',
          subtitle: 'Stockage réfrigéré',
          value: _necessiteTemperatureControlee,
          icon: Icons.ac_unit,
          onChanged: (value) {
            setState(() {
              _necessiteTemperatureControlee = value;
            });
          },
        ),
        const SizedBox(height: 10),
        _buildMobileSwitchTile(
          title: 'Sécurité renforcée',
          subtitle: 'Produits de valeur',
          value: _necessiteSecuriteRenforcee,
          icon: Icons.security,
          onChanged: (value) {
            setState(() {
              _necessiteSecuriteRenforcee = value;
            });
          },
        ),
        const SizedBox(height: 10),
        _buildMobileSwitchTile(
          title: 'Produits dangereux',
          subtitle: 'Chimiques ou inflammables',
          value: _produitsDangereux,
          icon: Icons.dangerous,
          onChanged: (value) {
            setState(() {
              _produitsDangereux = value;
            });
          },
        ),
        const SizedBox(height: 10),
        _buildMobileSwitchTile(
          title: 'Manutention spéciale',
          subtitle: 'Produits fragiles',
          value: _necessiteManutentionSpeciale,
          icon: Icons.pan_tool,
          onChanged: (value) {
            setState(() {
              _necessiteManutentionSpeciale = value;
            });
          },
        ),
      ],
    );
  }

  Widget _buildMobileSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required IconData icon,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: value ? AppColors.orange.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              value ? AppColors.orange.withOpacity(0.3) : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: value
                  ? AppColors.orange.withOpacity(0.1)
                  : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              icon,
              color: value ? AppColors.orange : Colors.grey.shade600,
              size: 16,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: value ? AppColors.orange : Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppColors.orange,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  // ===== SERVICES SELECTOR MOBILE =====
  Widget _buildMobileServicesSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.build, color: AppColors.orange, size: 18),
            const SizedBox(width: 6),
            const Text(
              'Services demandés',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _servicesDisponibles.map((service) {
            final isSelected = _servicesDemandes.contains(service);
            return FilterChip(
              label: Text(
                service,
                style: const TextStyle(fontSize: 12),
              ),
              selected: isSelected,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _servicesDemandes.add(service);
                  } else {
                    _servicesDemandes.remove(service);
                  }
                });
              },
              selectedColor: AppColors.orange.withOpacity(0.2),
              checkmarkColor: AppColors.orange,
              labelStyle: TextStyle(
                color: isSelected ? AppColors.orange : Colors.grey.shade700,
                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              ),
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            );
          }).toList(),
        ),
      ],
    );
  }

  // ===== TOGGLE ACTIF MOBILE =====
  Widget _buildMobileToggleActif() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _isActif ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _isActif ? Colors.green.shade200 : Colors.orange.shade200,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: _isActif ? Colors.green.shade100 : Colors.orange.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isActif ? Icons.check_circle : Icons.pause_circle,
              color: _isActif ? Colors.green.shade700 : Colors.orange.shade700,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statut de l\'entreprise',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _isActif
                        ? Colors.green.shade800
                        : Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _isActif ? 'Active et autorisée' : 'Inactive et suspendue',
                  style: TextStyle(
                    fontSize: 11,
                    color: _isActif
                        ? Colors.green.shade600
                        : Colors.orange.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isActif,
            onChanged: (bool value) {
              setState(() {
                _isActif = value;
              });
            },
            activeColor: Colors.green.shade600,
            inactiveThumbColor: Colors.orange.shade600,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileToggleFacturation() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _facturationActive ? Colors.blue.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color:
              _facturationActive ? Colors.blue.shade200 : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: _facturationActive
                  ? Colors.blue.shade100
                  : Colors.grey.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _facturationActive
                  ? Icons.receipt_long
                  : Icons.receipt_long_outlined,
              color: _facturationActive
                  ? Colors.blue.shade700
                  : Colors.grey.shade700,
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Facturation active',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: _facturationActive
                        ? Colors.blue.shade800
                        : Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  _facturationActive
                      ? 'Facturation automatique'
                      : 'Facturation suspendue',
                  style: TextStyle(
                    fontSize: 11,
                    color: _facturationActive
                        ? Colors.blue.shade600
                        : Colors.grey.shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _facturationActive,
            onChanged: (bool value) {
              setState(() {
                _facturationActive = value;
              });
            },
            activeColor: Colors.blue.shade600,
            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    print('📱 BottomSheet entreprise - build()');

    return DraggableScrollableSheet(
      initialChildSize: 0.95,
      minChildSize: 0.6,
      maxChildSize: 0.98,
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
            // ===== POIGNÉE DU BOTTOM SHEET =====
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

            // ===== HEADER =====
            Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    AppColors.orange.withOpacity(0.1),
                    AppColors.orange.withOpacity(0.05),
                  ],
                ),
                border: Border(
                  bottom: BorderSide(color: Colors.grey.shade200, width: 1),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: AppColors.orange,
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.orange.withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Icon(
                      _isSubmitting
                          ? Icons.hourglass_empty
                          : _estModeModification
                              ? Icons.edit_outlined
                              : Icons.add_business_outlined,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _isSubmitting
                              ? (_estModeModification
                                  ? 'Modification...'
                                  : 'Création...')
                              : (_estModeModification
                                  ? 'Modifier entreprise'
                                  : 'Nouvelle entreprise'),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _isSubmitting
                              ? _progressMessage
                              : 'Interface mobile optimisée',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _isSubmitting ? null : _fermerBottomSheet,
                    icon: const Icon(Icons.close, color: Colors.grey),
                    style: IconButton.styleFrom(
                      backgroundColor: Colors.grey.shade100,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
            ),

            // ===== BARRE DE PROGRESSION =====
            if (_isSubmitting)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                color: Colors.white,
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(6),
                      child: LinearProgressIndicator(
                        value: _progressValue,
                        backgroundColor: Colors.grey.shade300,
                        valueColor:
                            AlwaysStoppedAnimation<Color>(AppColors.orange),
                        minHeight: 6,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${(_progressValue * 100).toInt()}% - $_progressMessage',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.orange,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),

            // ===== CONTENU DU FORMULAIRE =====
            Expanded(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.grey.shade50,
                      Colors.white,
                    ],
                  ),
                ),
                child: SingleChildScrollView(
                  controller: scrollController,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // ===== INFORMATIONS PRINCIPALES =====
                      _buildMobileSection(
                        title: 'Informations principales',
                        icon: Icons.business_outlined,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _nomEntrepriseController,
                            hint:
                                'Nom de l\'entreprise (ex: SARL TechnoMax...)',
                            prefixIcon: Icons.business,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _descriptionController,
                            hint: 'Description des activités',
                            prefixIcon: Icons.description,
                            onTap: () {},
                            maxLines: 3,
                          ),
                          const SizedBox(height: 14),
                          _buildMobileSelectionSecteurActivite(),
                          const SizedBox(height: 14),
                          _buildMobileSelectionTypeEntreprise(),
                        ],
                      ),

                      // ===== LOCALISATION =====
                      _buildMobileSection(
                        title: 'Localisation',
                        icon: Icons.location_on_outlined,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _adresseController,
                            hint: 'Adresse complète',
                            prefixIcon: Icons.home,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _villeController,
                            hint: 'Ville',
                            prefixIcon: Icons.location_city,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _codePostalController,
                                  hint: 'Code postal',
                                  prefixIcon: Icons.mail,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                flex: 2,
                                child: _buildMobileSelectionPays(),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // ===== CONTACT =====
                      _buildMobileSection(
                        title: 'Informations de contact',
                        icon: Icons.contact_phone_outlined,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _telephoneController,
                            hint: 'Téléphone principal',
                            prefixIcon: Icons.phone,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _emailController,
                            hint: 'Email principal',
                            prefixIcon: Icons.email,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _siteWebController,
                            hint: 'Site web (optionnel)',
                            prefixIcon: Icons.language,
                            onTap: () {},
                          ),
                          const SizedBox(height: 18),
                          const Text(
                            'Contact principal',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: Colors.black87,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _prenomContactController,
                                  hint: 'Prénom',
                                  prefixIcon: Icons.person,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _nomContactController,
                                  hint: 'Nom',
                                  prefixIcon: Icons.person_outline,
                                  onTap: () {},
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _fonctionContactController,
                            hint: 'Fonction',
                            prefixIcon: Icons.work,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _telephoneContactController,
                                  hint: 'Téléphone',
                                  prefixIcon: Icons.phone_android,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _emailContactController,
                                  hint: 'Email',
                                  prefixIcon: Icons.alternate_email,
                                  onTap: () {},
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      const SizedBox(height: 20),
                      _buildMobileSection(
                        title: 'Informations légales',
                        icon: Icons.gavel_outlined,
                        children: [
                          ModelChampsAvecSuffixe(
                            controller: _numeroRegistreCommerceController,
                            hint: 'Numéro du registre du commerce',
                            prefixIcon: Icons.badge,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _numeroIdentificationFiscaleController,
                            hint: 'Numéro d\'identification fiscale',
                            prefixIcon: Icons.receipt_long,
                            onTap: () {},
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _numeroTVAController,
                            hint: 'Numéro de TVA',
                            prefixIcon: Icons.percent,
                            onTap: () {},
                          ),
                        ],
                      ),

                      // ===== CONTRAT ET STOCKAGE =====
                      _buildMobileSection(
                        title: 'Contrat et stockage',
                        icon: Icons.warehouse_outlined,
                        children: [
                          _buildMobileSelectionTypeContrat(),
                          const SizedBox(height: 14),
                          _buildMobileSelectionModalitePaiement(),
                          const SizedBox(height: 14),
                          _buildMobileDatePicker(
                            label: 'Date début contrat',
                            selectedDate: _dateDebutContrat,
                            onDateSelected: (date) {
                              setState(() {
                                _dateDebutContrat = date;
                              });
                            },
                            icon: Icons.calendar_today,
                          ),
                          const SizedBox(height: 14),
                          _buildMobileDatePicker(
                            label: 'Date fin contrat',
                            selectedDate: _dateFinContrat,
                            onDateSelected: (date) {
                              setState(() {
                                _dateFinContrat = date;
                              });
                            },
                            icon: Icons.event,
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _tarifStockageController,
                                  hint: 'Tarif en FCFA',
                                  prefixIcon: Icons.attach_money,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: _buildMobileSelectionUniteFacturation(),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _espaceAlloueController,
                                  hint: 'Espace en m²',
                                  prefixIcon: Icons.square_foot,
                                  onTap: () {},
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: ModelChampsAvecSuffixe(
                                  controller: _zoneStockageController,
                                  hint: 'Zone/Allée/Étagère',
                                  prefixIcon: Icons.location_searching,
                                  onTap: () {},
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),

                      // ===== BESOINS SPÉCIAUX ET SERVICES =====
                      _buildMobileSection(
                        title: 'Besoins spéciaux et services',
                        icon: Icons.settings_outlined,
                        children: [
                          _buildMobileBesoinsSpeciaux(),
                          const SizedBox(height: 20),
                          _buildMobileServicesSelector(),
                        ],
                      ),

                      // ===== LOGO ET CONFIGURATION =====
                      _buildMobileSection(
                        title: 'Logo et configuration',
                        icon: Icons.image_outlined,
                        children: [
                          // Section Image
                          Center(
                            child: ImageForm(
                              initialImage: _selectedLogo,
                              onImageSelected: (image) {
                                setState(() {
                                  _selectedLogo = image;
                                });
                              },
                              label: 'Logo de l\'entreprise',
                              width: 140,
                              height: 120,
                            ),
                          ),

                          const SizedBox(height: 18),

                          // Section Configuration
                          ModelChampsAvecSuffixe(
                            controller: _conditionsSpecialesController,
                            hint: 'Conditions particulières de stockage',
                            prefixIcon: Icons.rule,
                            onTap: () {},
                            maxLines: 3,
                          ),
                          const SizedBox(height: 14),
                          ModelChampsAvecSuffixe(
                            controller: _commentairesController,
                            hint: 'Commentaires ou notes supplémentaires',
                            prefixIcon: Icons.comment,
                            onTap: () {},
                            maxLines: 3,
                          ),

                          const SizedBox(height: 18),

                          // Toggles de statut
                          _buildMobileToggleActif(),
                          const SizedBox(height: 12),
                          _buildMobileToggleFacturation(),
                        ],
                      ),

                      const SizedBox(height: 20),
                      // ===== BOUTONS D'ACTION =====
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.08),
                              blurRadius: 16,
                              spreadRadius: 1,
                              offset: const Offset(0, -4),
                            ),
                          ],
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(16),
                            topRight: Radius.circular(16),
                          ),
                        ),
                        child: Row(
                          children: [
                            // Bouton Annuler
                            Expanded(
                              child: Container(
                                height: 54,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: _isSubmitting
                                        ? Colors.grey.shade300
                                        : Colors.grey.shade400,
                                    width: 1.5,
                                  ),
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap: _isSubmitting
                                        ? null
                                        : _fermerBottomSheet,
                                    child: Center(
                                      child: Text(
                                        'ANNULER',
                                        style: TextStyle(
                                          color: _isSubmitting
                                              ? Colors.grey.shade400
                                              : Colors.grey.shade700,
                                          fontWeight: FontWeight.w600,
                                          fontSize: 15,
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            // Bouton Principal
                            Expanded(
                              flex: 2,
                              child: Container(
                                height: 54,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(12),
                                  gradient: _isSubmitting
                                      ? null
                                      : LinearGradient(
                                          begin: Alignment.topLeft,
                                          end: Alignment.bottomRight,
                                          colors: [
                                            AppColors.orange,
                                            AppColors.orange.withOpacity(0.8),
                                          ],
                                        ),
                                  color: _isSubmitting
                                      ? Colors.grey.shade400
                                      : null,
                                  boxShadow: _isSubmitting
                                      ? null
                                      : [
                                          BoxShadow(
                                            color: AppColors.orange
                                                .withOpacity(0.3),
                                            blurRadius: 12,
                                            offset: const Offset(0, 4),
                                          ),
                                        ],
                                ),
                                child: Material(
                                  color: Colors.transparent,
                                  child: InkWell(
                                    borderRadius: BorderRadius.circular(12),
                                    onTap:
                                        _isSubmitting ? null : _saveEntreprise,
                                    child: Center(
                                      child: _isSubmitting
                                          ? const SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2.5,
                                                valueColor:
                                                    AlwaysStoppedAnimation<
                                                        Color>(Colors.white),
                                              ),
                                            )
                                          : Row(
                                              mainAxisAlignment:
                                                  MainAxisAlignment.center,
                                              children: [
                                                Icon(
                                                  _estModeModification
                                                      ? Icons.update
                                                      : Icons.add_business,
                                                  color: Colors.white,
                                                  size: 22,
                                                ),
                                                const SizedBox(width: 8),
                                                Text(
                                                  _estModeModification
                                                      ? 'MODIFIER'
                                                      : 'CRÉER',
                                                  style: const TextStyle(
                                                    color: Colors.white,
                                                    fontWeight: FontWeight.bold,
                                                    fontSize: 15,
                                                  ),
                                                ),
                                              ],
                                            ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ), // ===== INFORMATIONS LÉGALES =====
          ],
        ),
      ),
    );
  }

  // ===== MÉTHODE STATIQUE POUR AFFICHER LE BOTTOMSHEET =====
  static Future<T?> show<T>({
    required BuildContext context,
    Function? onEntrepriseSaved,
    Map<String, dynamic>? entrepriseAModifier,
    VoidCallback? onSheetOpen,
    VoidCallback? onSheetClose,
    bool isDismissible = true,
    bool enableDrag = true,
  }) {
    print('📱 AjouterEntrepriseYediePhone.show() appelée');

    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      backgroundColor: Colors.transparent,
      useSafeArea: true,
      builder: (context) {
        print('📱 Builder du BottomSheet appelé');
        return AjouterEntrepriseYediePhone(
          onEntrepriseSaved: onEntrepriseSaved,
          entrepriseAModifier: entrepriseAModifier,
          onSheetOpen: onSheetOpen,
          onSheetClose: onSheetClose,
        );
      },
    );
  }
}
