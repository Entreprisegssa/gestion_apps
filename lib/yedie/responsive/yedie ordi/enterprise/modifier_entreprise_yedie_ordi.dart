import 'dart:async';
import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:gestion_apps/com%20un/data/donnees_tableau.dart';
import 'package:gestion_apps/com%20un/functions/class_compression_images.dart';
import 'package:gestion_apps/com%20un/functions/fonctions_firebase.dart';
import 'package:gestion_apps/com%20un/functions/get_image.dart';
import 'package:gestion_apps/com%20un/menu%20com1/notifications/service_notification.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_avec_recherche.dart';
import 'package:gestion_apps/com%20un/models/champs_selection_singuliere.dart';
import 'package:gestion_apps/com%20un/models/image_form.dart';
import 'package:gestion_apps/com%20un/models/model_champs_avec_suffixe.dart';

import 'package:gestion_apps/variable/couleur.dart';

class ModifierEntrepriseYedieOrdi extends StatefulWidget {
  final Map<String, dynamic> entreprise;
  final Function(Map<String, dynamic>) onModified;
  final VoidCallback onClose;

  const ModifierEntrepriseYedieOrdi({
    super.key,
    required this.entreprise,
    required this.onModified,
    required this.onClose,
  });

  @override
  State<ModifierEntrepriseYedieOrdi> createState() =>
      _ModifierEntrepriseYedieOrdiState();
}

class _ModifierEntrepriseYedieOrdiState
    extends State<ModifierEntrepriseYedieOrdi>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _animation;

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

  bool _isModifying = false;
  String _progressMessage = '';
  double _progressValue = 0.0;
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

    // Configuration de l'animation
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    // Démarrer l'animation
    _animationController.forward();

    // Initialiser les contrôleurs avec les données de l'entreprise
    _initialiserFormulaire();
  }

  void _initialiserFormulaire() {
    final entreprise = widget.entreprise;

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
    _espaceAlloueController.text = entreprise['espaceAlloue']?.toString() ?? '';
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
    _servicesDemandes = List<String>.from(entreprise['servicesDemandes'] ?? []);
    _conditionsSpecialesController.text =
        entreprise['conditionsSpeciales'] ?? '';
    _commentairesController.text = entreprise['commentaires'] ?? '';
    _isActif = entreprise['isActif'] ?? true;
    _facturationActive = entreprise['facturationActive'] ?? true;
  }

  @override
  void dispose() {
    _animationController.dispose();
    // Disposal de tous les contrôleurs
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

  // Fermer le panneau avec animation
  void _closePanel() {
    _animationController.reverse().then((_) {
      widget.onClose();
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

  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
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
  Future<String?> _processImageUploadOptimized(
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
    return null;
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
          'uploadedBy': 'entreprise_modification_form',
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

  // ===== MODIFICATION PRINCIPALE =====
  Future<void> _saveModifications() async {
    if (!_validateForm()) return;

    setState(() {
      _isModifying = true;
      _progressValue = 0.0;
      _progressMessage = 'Initialisation...';
    });

    try {
      print("🔄 Début de la modification de l'entreprise");

      // Capturer les anciennes valeurs pour la notification
      final oldEntrepriseName = widget.entreprise['nomEntreprise'] ?? '';
      final oldSecteurActivite = widget.entreprise['secteurActivite'] ?? '';
      final oldVille = widget.entreprise['ville'] ?? '';
      final oldTelephone = widget.entreprise['telephone'] ?? '';
      final oldEmail = widget.entreprise['email'] ?? '';
      final oldIsActif = widget.entreprise['isActif'] ?? true;

      // Déterminer les changements
      bool nameChanged =
          oldEntrepriseName != _nomEntrepriseController.text.trim();
      bool secteurChanged = oldSecteurActivite != _selectedSecteurActivite;
      bool villeChanged = oldVille != _villeController.text.trim();
      bool telephoneChanged = oldTelephone != _telephoneController.text.trim();
      bool emailChanged = oldEmail != _emailController.text.trim();
      bool statusChanged = oldIsActif != _isActif;

      _updateProgress('Préparation des données...', 0.1);

      String? logoUrl = widget.entreprise['logoUrl'];

      // Upload du nouveau logo si nécessaire
      if (_selectedLogo != null &&
          _selectedLogo != widget.entreprise['logoUrl']) {
        _updateProgress('Upload du logo...', 0.3);
        logoUrl = await _processImageUploadOptimized(
          _selectedLogo!,
          _nomEntrepriseController.text.trim(),
          'entreprises_yedie',
        );
      }

      _updateProgress('Modification de l\'entreprise...', 0.6);

      final Map<String, dynamic> entrepriseData = {
        'nomEntreprise': _nomEntrepriseController.text.trim(),
        'description': _descriptionController.text.trim().isEmpty
            ? null
            : _descriptionController.text.trim(),
        'logoUrl': logoUrl,
        'secteurActivite': _selectedSecteurActivite,
        'typeEntreprise': _selectedTypeEntreprise,

        // Localisation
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

        // Contact entreprise
        'telephone': _telephoneController.text.trim().isEmpty
            ? null
            : _telephoneController.text.trim(),
        'email': _emailController.text.trim().isEmpty
            ? null
            : _emailController.text.trim(),
        'siteWeb': _siteWebController.text.trim().isEmpty
            ? null
            : _siteWebController.text.trim(),

        // Contact principal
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

        // Informations légales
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

        // Contrat et stockage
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
        'zoneStockage': _zoneStockageController.text.trim().isEmpty
            ? null
            : _zoneStockageController.text.trim(),
        'modalitePaiement': _selectedModalitePaiement,

        // Besoins spéciaux
        'necessiteTemperatureControlee': _necessiteTemperatureControlee,
        'necessiteSecuriteRenforcee': _necessiteSecuriteRenforcee,
        'produitsDangereux': _produitsDangereux,
        'necessiteManutentionSpeciale': _necessiteManutentionSpeciale,
        'servicesDemandes': _servicesDemandes,

        // Configuration
        'conditionsSpeciales':
            _conditionsSpecialesController.text.trim().isEmpty
                ? null
                : _conditionsSpecialesController.text.trim(),
        'commentaires': _commentairesController.text.trim().isEmpty
            ? null
            : _commentairesController.text.trim(),
        'isActif': _isActif,
        'facturationActive': _facturationActive,

        // Métadonnées
        'lastModified': FieldValue.serverTimestamp(),
        'derniereModificationPar':
            'admin', // TODO: Remplacer par l'utilisateur connecté
        'derniereModificationParId':
            'admin_id', // TODO: Remplacer par l'ID utilisateur connecté
      };

      _updateProgress('Sauvegarde...', 0.8);

      // Mettre à jour l'entreprise
      await _firebaseHelper.updateDocument(
        collectionPath: 'entreprises_yedie',
        documentId: widget.entreprise['idEntreprise'],
        data: entrepriseData,
        merge: true,
      );

      // Créer l'entreprise modifiée pour le callback
      final modifiedEntreprise = Map<String, dynamic>.from(widget.entreprise);
      modifiedEntreprise.addAll(entrepriseData);
      modifiedEntreprise['lastModified'] = Timestamp.now();

      _updateProgress('Finalisation...', 1.0);

      // Notification système
      await NotificationService().createSystemNotification(
        title: 'Entreprise modifiée',
        body: _buildNotificationBody(
          nameChanged: nameChanged,
          secteurChanged: secteurChanged,
          statusChanged: statusChanged,
          oldEntrepriseName: oldEntrepriseName,
          newEntrepriseName: modifiedEntreprise['nomEntreprise'],
        ),
        type: 'entreprise_modification',
        additionalData: _buildNotificationData(
          oldEntrepriseName: oldEntrepriseName,
          newEntrepriseName: modifiedEntreprise['nomEntreprise'],
          entrepriseId: modifiedEntreprise['idEntreprise'],
          nameChanged: nameChanged,
          secteurChanged: secteurChanged,
          villeChanged: villeChanged,
          telephoneChanged: telephoneChanged,
          emailChanged: emailChanged,
          statusChanged: statusChanged,
        ),
      );

      // Appeler le callback de modification
      widget.onModified(modifiedEntreprise);

      _showSuccessMessage('Entreprise modifiée avec succès');

      // Fermer le panneau
      _closePanel();
    } catch (e) {
      print('❌ ERREUR GLOBALE: $e');
      _showErrorMessage('Erreur lors de la modification: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isModifying = false;
          _progressValue = 0.0;
          _progressMessage = '';
        });
      }
    }
  }

  // Construction des données pour la notification
  Map<String, dynamic> _buildNotificationData({
    required String oldEntrepriseName,
    required String newEntrepriseName,
    required String entrepriseId,
    required bool nameChanged,
    required bool secteurChanged,
    required bool villeChanged,
    required bool telephoneChanged,
    required bool emailChanged,
    required bool statusChanged,
  }) {
    return {
      'entrepriseId': entrepriseId,
      'oldEntrepriseName': oldEntrepriseName,
      'newEntrepriseName': newEntrepriseName,
      'numberOfChanges': [
        nameChanged,
        secteurChanged,
        villeChanged,
        telephoneChanged,
        emailChanged,
        statusChanged,
      ].where((changed) => changed).length,
      'modifiedAt': DateTime.now().toIso8601String(),
      'changes': {
        if (nameChanged)
          'name': {'from': oldEntrepriseName, 'to': newEntrepriseName},
        if (secteurChanged) 'secteur': 'modified',
        if (villeChanged) 'ville': 'modified',
        if (telephoneChanged) 'telephone': 'modified',
        if (emailChanged) 'email': 'modified',
        if (statusChanged) 'status': 'modified',
      },
    };
  }

  String _buildNotificationBody({
    required bool nameChanged,
    required bool secteurChanged,
    required bool statusChanged,
    required String oldEntrepriseName,
    required String newEntrepriseName,
  }) {
    List<String> changes = [];

    if (nameChanged) changes.add('nom modifié');
    if (secteurChanged) changes.add('secteur modifié');
    if (statusChanged) changes.add('statut modifié');

    String mainEntrepriseName =
        nameChanged ? newEntrepriseName : oldEntrepriseName;
    String changeSummary =
        changes.isNotEmpty ? changes.join(', ') : 'informations modifiées';

    return 'L\'entreprise "$mainEntrepriseName" a été modifiée ($changeSummary)';
  }

  // ===== MESSAGES =====
  void _showErrorMessage(String message) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Row(
            children: [
              const Icon(Icons.error_outline, color: Colors.white),
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 4),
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
              const SizedBox(width: 8),
              Expanded(child: Text(message)),
            ],
          ),
          backgroundColor: Colors.green.shade600,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          duration: const Duration(seconds: 3),
        ),
      );
    }
  } // ===== WIDGETS DE SÉLECTION =====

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
              label: Text(service),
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
                fontSize: 14,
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
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: value ? AppColors.orange.withOpacity(0.05) : Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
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
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(
              icon,
              color: value ? AppColors.orange : Colors.grey.shade600,
              size: 18,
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
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: value ? AppColors.orange : Colors.black87,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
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
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _isActif ? Colors.green.shade50 : Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _isActif ? Colors.green.shade200 : Colors.red.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (_isActif ? Colors.green : Colors.red).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _isActif ? Icons.business : Icons.business_outlined,
              color: _isActif ? Colors.green : Colors.red,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Statut de l\'entreprise',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: (_isActif ? Colors.green : Colors.red).shade700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isActif
                      ? 'Entreprise active et autorisée'
                      : 'Entreprise inactive et suspendue',
                  style: TextStyle(
                    fontSize: 12,
                    color: (_isActif ? Colors.green : Colors.red).shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _isActif,
            onChanged: (value) => setState(() => _isActif = value),
            activeColor: Colors.green,
            inactiveThumbColor: Colors.red,
          ),
        ],
      ),
    );
  }

  Widget _buildToggleFacturation() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _facturationActive ? Colors.blue.shade50 : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _facturationActive
              ? Colors.blue.shade200
              : Colors.orange.shade200,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: (_facturationActive ? Colors.blue : Colors.orange)
                  .withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _facturationActive ? Icons.payment : Icons.pause_circle_outline,
              color: _facturationActive ? Colors.blue : Colors.orange,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Facturation',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: (_facturationActive ? Colors.blue : Colors.orange)
                        .shade700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _facturationActive
                      ? 'Facturation automatique activée'
                      : 'Facturation suspendue',
                  style: TextStyle(
                    fontSize: 12,
                    color: (_facturationActive ? Colors.blue : Colors.orange)
                        .shade600,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: _facturationActive,
            onChanged: (value) => setState(() => _facturationActive = value),
            activeColor: Colors.blue,
            inactiveThumbColor: Colors.orange,
          ),
        ],
      ),
    );
  }

  // ===== HEADER FIXE =====
  Widget _buildFixedHeader() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            AppColors.orange,
            AppColors.orange.withOpacity(0.8),
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.orange.withOpacity(0.3),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isModifying ? Icons.hourglass_empty : Icons.business,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _isModifying ? 'MODIFICATION...' : 'MODIFIER ENTREPRISE',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isModifying
                          ? _progressMessage
                          : 'Modification de ${widget.entreprise['nomEntreprise'] ?? 'l\'entreprise'}',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.close, color: Colors.white),
                onPressed: _isModifying ? null : _closePanel,
              ),
            ],
          ),
          if (_isModifying) ...[
            const SizedBox(height: 16),
            Column(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: _progressValue,
                    backgroundColor: Colors.white.withOpacity(0.3),
                    valueColor:
                        const AlwaysStoppedAnimation<Color>(Colors.white),
                    minHeight: 6,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '${(_progressValue * 100).toInt()}%',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity(0.9),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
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
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.grey.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
              border: Border(bottom: BorderSide(color: Colors.grey.shade200)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppColors.orange.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, color: AppColors.orange, size: 20),
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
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
  } // ===== BOUTONS D'ACTION =====

  Widget _buildScrollableActionButton() {
    return Column(
      children: [
        if (_isModifying) ...[
          Container(
            padding: const EdgeInsets.all(12),
            margin: const EdgeInsets.only(bottom: 16),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.blue.shade200),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, color: Colors.blue.shade600, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Modification en cours... Veuillez patienter sans fermer cette page.',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.blue.shade700,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        Row(
          children: [
            Expanded(
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.grey.shade300,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.3),
                      blurRadius: 8,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _isModifying ? null : _closePanel,
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.close, color: Colors.white, size: 24),
                        SizedBox(width: 12),
                        Text(
                          'ANNULER',
                          style: TextStyle(
                            fontSize: 16,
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
            const SizedBox(width: 16),
            Expanded(
              child: Container(
                height: 56,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  gradient: _isModifying
                      ? null
                      : LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            AppColors.orange,
                            AppColors.orange.withOpacity(0.8),
                          ],
                        ),
                  color: _isModifying ? Colors.grey.shade400 : null,
                  boxShadow: _isModifying
                      ? null
                      : [
                          BoxShadow(
                            color: AppColors.orange.withOpacity(0.3),
                            blurRadius: 8,
                            offset: const Offset(0, 4),
                          ),
                        ],
                ),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: _isModifying ? null : _saveModifications,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (_isModifying) ...[
                          const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              valueColor:
                                  AlwaysStoppedAnimation<Color>(Colors.white),
                            ),
                          ),
                          const SizedBox(width: 12),
                        ] else ...[
                          const Icon(Icons.update,
                              color: Colors.white, size: 24),
                          const SizedBox(width: 12),
                        ],
                        Text(
                          _isModifying ? 'MODIFICATION...' : 'MODIFIER',
                          style: const TextStyle(
                            fontSize: 16,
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
          ],
        ),
      ],
    );
  }

  // ===== INTERFACE PRINCIPALE =====
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.5,
          child: Transform.translate(
            offset: Offset(
              MediaQuery.of(context).size.width * 0.5 * _animation.value,
              0,
            ),
            child: Material(
              elevation: 16,
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.grey.shade50, Colors.white],
                  ),
                ),
                child: Column(
                  children: [
                    _buildFixedHeader(),
                    Expanded(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Section informations principales
                            _buildSection(
                              title: 'Informations principales',
                              icon: Icons.business,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _nomEntrepriseController,
                                  hint: 'Nom de l\'entreprise *',
                                  prefixIcon: Icons.business,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                ModelChampsAvecSuffixe(
                                  controller: _descriptionController,
                                  hint: 'Description (optionnel)',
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

                            const SizedBox(height: 24),

                            // Section localisation
                            _buildSection(
                              title: 'Localisation',
                              icon: Icons.location_on,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _adresseController,
                                  hint: 'Adresse complète',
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
                                        prefixIcon: Icons.location_city,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _codePostalController,
                                        hint: 'Code postal',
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

                            const SizedBox(height: 24),

                            // Section contact
                            _buildSection(
                              title: 'Informations de contact',
                              icon: Icons.contact_phone,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _telephoneController,
                                        hint: 'Téléphone principal *',
                                        prefixIcon: Icons.phone,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _emailController,
                                        hint: 'Email principal *',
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
                                  prefixIcon: Icons.language,
                                  onTap: () {},
                                ),
                                const SizedBox(height: 20),
                                const Text(
                                  'Contact principal',
                                  style: TextStyle(
                                    fontSize: 16,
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
                                    const SizedBox(width: 16),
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
                                const SizedBox(height: 20),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _fonctionContactController,
                                        hint: 'Fonction',
                                        prefixIcon: Icons.work,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _telephoneContactController,
                                        hint: 'Téléphone',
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
                                  prefixIcon: Icons.alternate_email,
                                  onTap: () {},
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Section informations légales
                            _buildSection(
                              title: 'Informations légales',
                              icon: Icons.gavel,
                              children: [
                                ModelChampsAvecSuffixe(
                                  controller: _numeroRegistreCommerceController,
                                  hint: 'Numéro du registre du commerce',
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
                                        prefixIcon: Icons.receipt_long,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
                                    Expanded(
                                      child: ModelChampsAvecSuffixe(
                                        controller: _numeroTVAController,
                                        hint: 'Numéro de TVA',
                                        prefixIcon: Icons.percent,
                                        onTap: () {},
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Section contrat et stockage
                            _buildSection(
                              title: 'Contrat et stockage',
                              icon: Icons.warehouse,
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
                                        prefixIcon: Icons.square_foot,
                                        onTap: () {},
                                      ),
                                    ),
                                    const SizedBox(width: 16),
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

                            const SizedBox(height: 24),

                            // Section besoins spéciaux
                            _buildSection(
                              title: 'Besoins spéciaux et services',
                              icon: Icons.settings,
                              children: [
                                _buildBesoinsSpeciaux(),
                                const SizedBox(height: 24),
                                _buildServicesSelector(),
                              ],
                            ),

                            const SizedBox(height: 24),

                            // Section logo et configuration
                            _buildSection(
                              title: 'Logo et configuration',
                              icon: Icons.image,
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    ImageForm(
                                      initialImage: _selectedLogo,
                                      onImageSelected: (image) {
                                        setState(() {
                                          _selectedLogo = image;
                                        });
                                      },
                                      label: 'Logo de l\'entreprise',
                                      width: 160,
                                      height: 160,
                                    ),
                                    const SizedBox(width: 24),
                                    Expanded(
                                      child: Column(
                                        children: [
                                          ModelChampsAvecSuffixe(
                                            controller:
                                                _conditionsSpecialesController,
                                            hint:
                                                'Conditions particulières de stockage',
                                            prefixIcon: Icons.rule,
                                            onTap: () {},
                                            maxLines: 3,
                                          ),
                                          const SizedBox(height: 20),
                                          ModelChampsAvecSuffixe(
                                            controller: _commentairesController,
                                            hint:
                                                'Commentaires ou notes supplémentaires',
                                            prefixIcon: Icons.comment,
                                            onTap: () {},
                                            maxLines: 3,
                                          ),
                                          const SizedBox(height: 20),
                                          _buildToggleActif(),
                                          const SizedBox(height: 16),
                                          _buildToggleFacturation(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),

                            const SizedBox(height: 40),

                            // ===== BOUTONS D'ACTION =====
                            _buildScrollableActionButton(),

                            // Espacement final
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
