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

class AjouterEntrepriseYedieTablet extends StatefulWidget {
  final Function? onEntrepriseSaved;
  final Map<String, dynamic>? entrepriseAModifier;
  final VoidCallback? onScreenOpen;
  final VoidCallback? onScreenClose;

  const AjouterEntrepriseYedieTablet({
    super.key,
    this.onEntrepriseSaved,
    this.entrepriseAModifier,
    this.onScreenOpen,
    this.onScreenClose,
  });

  @override
  State<AjouterEntrepriseYedieTablet> createState() =>
      _AjouterEntrepriseYedieTabletState();
}

class _AjouterEntrepriseYedieTabletState
    extends State<AjouterEntrepriseYedieTablet>
    with SingleTickerProviderStateMixin {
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

  // Animation pour tablet
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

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

  bool _isCreating = false;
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
    _initializeAnimation();
    _initialiserFormulaire();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.onScreenOpen != null) {
        widget.onScreenOpen!();
      }
    });
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(
      begin: 0.8,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.elasticOut,
    ));

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeInOut,
    ));

    _animationController.forward();
  }

  void _initialiserFormulaire() {
    if (widget.entrepriseAModifier != null) {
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
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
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

  // ===== FERMETURE AVEC CALLBACK =====
  void _fermerEcran() {
    _animationController.reverse().then((_) {
      if (widget.onScreenClose != null) {
        widget.onScreenClose!();
      }
      if (mounted) {
        Navigator.of(context).pop();
      }
    });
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

  // ===== WIDGETS DE SÉLECTION =====
  Widget _buildSelectionPays() {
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

  Widget _buildSelectionSecteurActivite() {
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

  Widget _buildSelectionTypeEntreprise() {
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

  Widget _buildSelectionTypeContrat() {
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

  Widget _buildSelectionUniteFacturation() {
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

  Widget _buildSelectionModalitePaiement() {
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
  } // ===== GESTION D'IMAGE =====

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
          'uploadedBy': 'entreprise_creation_form_tablet',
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
    if (!_validateForm()) return;

    setState(() {
      _isCreating = true;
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

      _updateProgress(
          _estModeModification ? 'Modification...' : 'Création...', 0.8);

      String? entrepriseId;
      if (_estModeModification) {
        await _firebaseHelper.updateDocument(
          collectionPath: 'entreprises_yedie',
          documentId: widget.entrepriseAModifier!['idEntreprise'],
          data: entrepriseData,
          merge: true,
        );
        entrepriseId = widget.entrepriseAModifier!['idEntreprise'];
      } else {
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
      }

      if (!_estModeModification && entrepriseId != null) {
        _updateProgress('Création des sous-collections...', 0.9);
        await _createSousCollections(entrepriseId);
      }

      _updateProgress('Finalisation...', 1.0);

      if (!_estModeModification) {
        _resetForm();
      }

      if (widget.onEntrepriseSaved != null) {
        widget.onEntrepriseSaved!();
      }

      _showSuccessMessage(_estModeModification
          ? 'Entreprise modifiée avec succès'
          : 'Entreprise créée avec succès');

      Future.delayed(const Duration(seconds: 1), () {
        if (mounted) {
          _fermerEcran();
        }
      });
    } catch (e) {
      _showErrorMessage('Erreur lors de la sauvegarde: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isCreating = false;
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

  void _resetForm() {
    _nomEntrepriseController.clear();
    _descriptionController.clear();
    _adresseController.clear();
    _villeController.clear();
    _codePostalController.clear();
    _telephoneController.clear();
    _emailController.clear();
    _siteWebController.clear();
    _nomContactController.clear();
    _prenomContactController.clear();
    _fonctionContactController.clear();
    _telephoneContactController.clear();
    _emailContactController.clear();
    _numeroRegistreCommerceController.clear();
    _numeroIdentificationFiscaleController.clear();
    _numeroTVAController.clear();
    _tarifStockageController.clear();
    _espaceAlloueController.clear();
    _zoneStockageController.clear();
    _conditionsSpecialesController.clear();
    _commentairesController.clear();

    setState(() {
      _selectedLogo = null;
      _selectedSecteurActivite = null;
      _selectedTypeEntreprise = null;
      _selectedPays = null;
      _selectedTypeContrat = null;
      _selectedUniteFacturation = null;
      _selectedModalitePaiement = null;
      _dateDebutContrat = null;
      _dateFinContrat = null;
      _isActif = true;
      _facturationActive = true;
      _necessiteTemperatureControlee = false;
      _necessiteSecuriteRenforcee = false;
      _produitsDangereux = false;
      _necessiteManutentionSpeciale = false;
      _servicesDemandes = [];
    });
  }

  // ===== MESSAGES =====
  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 4),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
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
              const Icon(Icons.check_circle_outline, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(fontSize: 16),
                ),
              ),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          duration: const Duration(seconds: 3),
          margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        ),
      );
    }
  }

  Widget _buildBesoinsSpeciaux() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.warning_amber, color: AppColors.orange, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Besoins spéciaux de stockage',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildSwitchTile(
          title: 'Température contrôlée',
          subtitle: 'Produits nécessitant un stockage réfrigéré',
          value: _necessiteTemperatureControlee,
          icon: Icons.ac_unit,
          onChanged: (value) {
            setState(() {
              _necessiteTemperatureControlee = value;
            });
          },
        ),
        const SizedBox(height: 12),
        _buildSwitchTile(
          title: 'Sécurité renforcée',
          subtitle: 'Produits de valeur nécessitant une sécurité accrue',
          value: _necessiteSecuriteRenforcee,
          icon: Icons.security,
          onChanged: (value) {
            setState(() {
              _necessiteSecuriteRenforcee = value;
            });
          },
        ),
        const SizedBox(height: 12),
        _buildSwitchTile(
          title: 'Produits dangereux',
          subtitle: 'Produits chimiques ou inflammables',
          value: _produitsDangereux,
          icon: Icons.dangerous,
          onChanged: (value) {
            setState(() {
              _produitsDangereux = value;
            });
          },
        ),
        const SizedBox(height: 12),
        _buildSwitchTile(
          title: 'Manutention spéciale',
          subtitle: 'Produits fragiles ou nécessitant un soin particulier',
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

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required IconData icon,
    required Function(bool) onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: value ? AppColors.orange.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              value ? AppColors.orange.withOpacity(0.3) : Colors.grey.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: value
                  ? AppColors.orange.withOpacity(0.1)
                  : Colors.grey.shade200,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              icon,
              color: value ? AppColors.orange : Colors.grey.shade600,
              size: 20,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: value ? AppColors.orange : Colors.black87,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 14,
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
          ),
        ],
      ),
    );
  }

  Widget _buildToggleActif() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _isActif ? Colors.green.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isActif ? Colors.green.shade200 : Colors.orange.shade200,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: _isActif ? Colors.green.shade100 : Colors.orange.shade100,
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isActif ? Icons.check_circle : Icons.pause_circle,
              color: _isActif ? Colors.green.shade700 : Colors.orange.shade700,
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statut de l\'entreprise',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _isActif
                        ? Colors.green.shade800
                        : Colors.orange.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isActif
                      ? 'Entreprise active et autorisée'
                      : 'Entreprise inactive et suspendue',
                  style: TextStyle(
                    fontSize: 14,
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
          ),
        ],
      ),
    );
  }

  Widget _buildToggleFacturation() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _facturationActive ? Colors.blue.shade50 : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color:
              _facturationActive ? Colors.blue.shade200 : Colors.grey.shade200,
          width: 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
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
              size: 24,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Facturation active',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _facturationActive
                        ? Colors.blue.shade800
                        : Colors.grey.shade800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _facturationActive
                      ? 'Facturation automatique activée'
                      : 'Facturation suspendue',
                  style: TextStyle(
                    fontSize: 14,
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
          ),
        ],
      ),
    );
  }

  // ===== HEADER ADAPTÉ POUR TABLET =====
  Widget _buildTabletHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.orange,
            AppColors.orange.withOpacity(0.85),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              _isCreating
                  ? Icons.hourglass_empty
                  : _estModeModification
                      ? Icons.edit_outlined
                      : Icons.add_business_outlined,
              color: Colors.white,
              size: 32,
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isCreating
                      ? (_estModeModification
                          ? 'MODIFICATION...'
                          : 'CRÉATION...')
                      : (_estModeModification
                          ? 'MODIFIER ENTREPRISE'
                          : 'CRÉER ENTREPRISE YEDIE'),
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _isCreating
                      ? _progressMessage
                      : 'Gestion optimisée pour tablette - Interface étendue',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white.withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.only(left: 16),
            child: IconButton(
              onPressed: _isCreating ? null : _fermerEcran,
              icon: const Icon(Icons.close, color: Colors.white, size: 28),
              tooltip: 'Fermer',
              style: IconButton.styleFrom(
                backgroundColor: Colors.white.withOpacity(0.2),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                padding: const EdgeInsets.all(12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ===== SECTION AVEC DESIGN AMÉLIORÉ =====
  Widget _buildTabletSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
    Widget? trailing,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.grey.shade50,
                  Colors.grey.shade100,
                ],
              ),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200, width: 1.5),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 24),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                ),
                if (trailing != null) trailing,
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  // ===== WIDGETS SPÉCIALISÉS =====
  Widget _buildDatePicker({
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
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade300),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          children: [
            Icon(icon, color: AppColors.orange, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade600,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    selectedDate != null
                        ? '${selectedDate.day.toString().padLeft(2, '0')}/${selectedDate.month.toString().padLeft(2, '0')}/${selectedDate.year}'
                        : 'Sélectionner une date',
                    style: TextStyle(
                      fontSize: 14,
                      color: selectedDate != null
                          ? Colors.black87
                          : Colors.grey.shade500,
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.calendar_today, color: Colors.grey.shade400, size: 18),
          ],
        ),
      ),
    );
  }

  Widget _buildServicesSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(Icons.build, color: AppColors.orange, size: 20),
            const SizedBox(width: 8),
            const Text(
              'Services demandés',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 12,
          runSpacing: 12,
          children: _servicesDisponibles.map((service) {
            final isSelected = _servicesDemandes.contains(service);
            return FilterChip(
              label: Text(
                service,
                style: const TextStyle(fontSize: 14),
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
            );
          }).toList(),
        ),
      ],
    );
  }

  Widget _buildTabletActionButtons() {
    return Row(
      children: [
        Expanded(
          flex: 1,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade300, width: 2),
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _isCreating ? null : _fermerEcran,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.close,
                        color: _isCreating ? Colors.grey : Colors.grey.shade700,
                        size: 24,
                      ),
                      const SizedBox(width: 12),
                      Text(
                        'ANNULER',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color:
                              _isCreating ? Colors.grey : Colors.grey.shade700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 2,
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              gradient: _isCreating
                  ? null
                  : LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        AppColors.orange,
                        AppColors.orange.withOpacity(0.8),
                      ],
                    ),
              color: _isCreating ? Colors.grey.shade400 : null,
              boxShadow: _isCreating
                  ? null
                  : [
                      BoxShadow(
                        color: AppColors.orange.withOpacity(0.4),
                        blurRadius: 12,
                        offset: const Offset(0, 6),
                      ),
                    ],
            ),
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _isCreating ? null : _saveEntreprise,
                child: Center(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (_isCreating) ...[
                        const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            strokeWidth: 3,
                            valueColor:
                                AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(width: 16),
                      ] else ...[
                        Icon(
                          _estModeModification
                              ? Icons.update
                              : Icons.add_business,
                          color: Colors.white,
                          size: 28,
                        ),
                        const SizedBox(width: 16),
                      ],
                      Text(
                        _isCreating
                            ? (_estModeModification
                                ? 'MODIFICATION...'
                                : 'CRÉATION...')
                            : (_estModeModification
                                ? 'MODIFIER ENTREPRISE'
                                : 'CRÉER ENTREPRISE'),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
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
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animationController,
      builder: (context, child) {
        return FadeTransition(
          opacity: _fadeAnimation,
          child: ScaleTransition(
            scale: _scaleAnimation,
            child: Scaffold(
              backgroundColor: Colors.grey.shade100,
              body: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey.shade100, Colors.white],
                  ),
                ),
                child: Column(
                  children: [
                    // ===== HEADER FIXE TABLET =====
                    _buildTabletHeader(),

                    // ===== BARRE DE PROGRESSION =====
                    if (_isCreating)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 12),
                        color: Colors.white,
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: LinearProgressIndicator(
                                value: _progressValue,
                                backgroundColor: Colors.grey.shade300,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                    AppColors.orange),
                                minHeight: 8,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              '${(_progressValue * 100).toInt()}% - $_progressMessage',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.orange,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),

                    // ===== CONTENU SCROLLABLE =====
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            // Bloc 1: Informations principales
                            _buildTabletSection(
                              title: 'Informations principales',
                              icon: Icons.business_outlined,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _nomEntrepriseController,
                                  hint:
                                      'Nom de l\'entreprise (ex: SARL TechnoMax...)',
                                  label: 'Nom de l\'entreprise *',
                                  prefixIcon: Icons.business,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                ModelChampsAvecSuffixe(
                                  controller: _descriptionController,
                                  hint:
                                      'Description des activités de l\'entreprise',
                                  label: 'Description',
                                  prefixIcon: Icons.description,
                                  onTap: () {},
                                  maxLines: 3,
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                        child:
                                            _buildSelectionSecteurActivite()),
                                    const SizedBox(width: 16),
                                    Expanded(
                                        child: _buildSelectionTypeEntreprise()),
                                  ],
                                ),
                              ],
                            ),

                            // Bloc 2: Localisation
                            _buildTabletSection(
                              title: 'Localisation',
                              icon: Icons.location_on_outlined,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _adresseController,
                                  hint: 'Adresse complète',
                                  label: 'Adresse',
                                  prefixIcon: Icons.home,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      flex: 2,
                                      child: ModelChampsAvecSuffixe(
                                        controller: _villeController,
                                        hint: 'Ville',
                                        label: 'Ville',
                                        prefixIcon: Icons.location_city,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _codePostalController,
                                        hint: 'Code postal',
                                        label: 'Code postal',
                                        prefixIcon: Icons.mail,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _buildSelectionPays(),
                              ],
                            ),

                            // Bloc 3: Contact
                            _buildTabletSection(
                              title: 'Informations de contact',
                              icon: Icons.contact_phone_outlined,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _telephoneController,
                                        hint: 'Téléphone principal',
                                        label: 'Téléphone *',
                                        prefixIcon: Icons.phone,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _emailController,
                                        hint: 'Email principal',
                                        label: 'Email *',
                                        prefixIcon: Icons.email,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                ModelChampsAvecSuffixe(
                                  controller: _siteWebController,
                                  hint: 'Site web (optionnel)',
                                  label: 'Site web',
                                  prefixIcon: Icons.language,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 24),
                                const Text(
                                  'Contact principal',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.black87,
                                  ),
                                ),
                                const SizedBox(height: 16),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _prenomContactController,
                                        hint: 'Prénom',
                                        label: 'Prénom du contact',
                                        prefixIcon: Icons.person,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _nomContactController,
                                        hint: 'Nom',
                                        label: 'Nom du contact',
                                        prefixIcon: Icons.person_outline,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _fonctionContactController,
                                        hint: 'Fonction',
                                        label: 'Fonction',
                                        prefixIcon: Icons.work,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _telephoneContactController,
                                        hint: 'Téléphone',
                                        label: 'Téléphone du contact',
                                        prefixIcon: Icons.phone_android,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                ModelChampsAvecSuffixe(
                                  controller: _emailContactController,
                                  hint: 'Email du contact',
                                  label: 'Email du contact',
                                  prefixIcon: Icons.alternate_email,
                                  onTap: () {},
                                ),
                              ],
                            ),

                            // Bloc 4: Informations légales
                            _buildTabletSection(
                              title: 'Informations légales',
                              icon: Icons.gavel_outlined,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _numeroRegistreCommerceController,
                                  hint: 'Numéro du registre du commerce',
                                  label: 'Registre du commerce',
                                  prefixIcon: Icons.badge,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller:
                                            _numeroIdentificationFiscaleController,
                                        hint:
                                            'Numéro d\'identification fiscale',
                                        label: 'Identification fiscale',
                                        prefixIcon: Icons.receipt_long,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _numeroTVAController,
                                        hint: 'Numéro de TVA',
                                        label: 'Numéro TVA',
                                        prefixIcon: Icons.percent,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            // Bloc 5: Contrat et stockage
                            _buildTabletSection(
                              title: 'Contrat et stockage',
                              icon: Icons.warehouse_outlined,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                        child: _buildSelectionTypeContrat()),
                                    const SizedBox(width: 16),
                                    Expanded(
                                        child:
                                            _buildSelectionModalitePaiement()),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _buildDatePicker(
                                        label: 'Date début contrat',
                                        selectedDate: _dateDebutContrat,
                                        onDateSelected: (date) {
                                          setState(() {
                                            _dateDebutContrat = date;
                                          });
                                        },
                                        icon: Icons.calendar_today,
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: _buildDatePicker(
                                        label: 'Date fin contrat',
                                        selectedDate: _dateFinContrat,
                                        onDateSelected: (date) {
                                          setState(() {
                                            _dateFinContrat = date;
                                          });
                                        },
                                        icon: Icons.event,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _tarifStockageController,
                                        hint: 'Tarif en FCFA',
                                        label: 'Tarif de stockage',
                                        prefixIcon: Icons.attach_money,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                        child:
                                            _buildSelectionUniteFacturation()),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _espaceAlloueController,
                                        hint: 'Espace en m²',
                                        label: 'Espace alloué',
                                        prefixIcon: Icons.square_foot,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _zoneStockageController,
                                        hint: 'Zone/Allée/Étagère',
                                        label: 'Zone de stockage',
                                        prefixIcon: Icons.location_searching,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            // Bloc 6: Besoins spéciaux et services
                            _buildTabletSection(
                              title: 'Besoins spéciaux et services',
                              icon: Icons.settings_outlined,
                              children: [
                                _buildBesoinsSpeciaux(),
                                const SizedBox(height: 24),
                                _buildServicesSelector(),
                              ],
                            ),

                            // Bloc 7: Logo et configuration
                            _buildTabletSection(
                              title: 'Logo et configuration',
                              icon: Icons.image_outlined,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    // Section Image
                                    Expanded(
                                      flex: 1,
                                      child: Center(
                                        child: ImageForm(
                                          initialImage: _selectedLogo,
                                          onImageSelected: (image) {
                                            setState(() {
                                              _selectedLogo = image;
                                            });
                                          },
                                          label: 'Logo de l\'entreprise',
                                          width: 180,
                                          height: 160,
                                        ),
                                      ),
                                    ),

                                    const SizedBox(width: 24),

                                    // Section Configuration
                                    Expanded(
                                      flex: 2,
                                      child: Column(
                                        children: [
                                          ModelChampsAvecSuffixe(
                                            controller:
                                                _conditionsSpecialesController,
                                            hint:
                                                'Conditions particulières de stockage',
                                            label: 'Conditions spéciales',
                                            prefixIcon: Icons.rule,
                                            onTap: () {},
                                            maxLines: 3,
                                          ),
                                          const SizedBox(height: 20),
                                          ModelChampsAvecSuffixe(
                                            controller: _commentairesController,
                                            hint:
                                                'Commentaires ou notes supplémentaires',
                                            label: 'Commentaires',
                                            prefixIcon: Icons.comment,
                                            onTap: () {},
                                            maxLines: 3,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),

                                const SizedBox(height: 24),
                                // Toggles de statut
                                Row(
                                  children: [
                                    Expanded(child: _buildToggleActif()),
                                    const SizedBox(width: 16),
                                    Expanded(child: _buildToggleFacturation()),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 32),

                            // ===== BOUTONS D'ACTION =====
                            _buildTabletActionButtons(),

                            const SizedBox(height: 24),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
