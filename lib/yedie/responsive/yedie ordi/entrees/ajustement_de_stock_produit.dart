import 'dart:ui';
import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:gestion_apps/com%20un/data/magasin_helper.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'package:gestion_apps/yedie/data%20yedie/class_ajustement_yedie.dart' as AjustementClasses;
import 'package:gestion_apps/yedie/data%20yedie/class_et_paramtre_yedie.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_entreprise.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/class_produits.dart';
import 'package:gestion_apps/yedie/firebasedata%20yedie/donnees_produits_entreprise.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_ajustement_yedie.dart';
import 'package:gestion_apps/yedie/model%20yedie/widget_selection_entreprise.dart';

class FormulaireAjustementYedie extends StatefulWidget {
  final Function(AjustementClasses.AjustementStockYedie)? onAjustementCreated;
  final Map<String, dynamic>? userData;
  final VoidCallback onClose;
  final EntreeStockYedie? entreeExistante;
  final bool showEntreeInfo;
  final String? magasinId; // ID DU MAGASIN

  const FormulaireAjustementYedie({
    super.key,
    this.onAjustementCreated,
    this.userData,
    required this.onClose,
    this.entreeExistante,
    this.showEntreeInfo = false,
    this.magasinId,
  });

  @override
  State<FormulaireAjustementYedie> createState() =>
      _FormulaireAjustementYedieState();
}

class _FormulaireAjustementYedieState extends State<FormulaireAjustementYedie>
    with SingleTickerProviderStateMixin {
  // ===== ANIMATION =====
  late AnimationController _animationController;
  late Animation<double> _animation;

  // ===== CONTRÔLEURS =====
  final TextEditingController _commentairesController = TextEditingController();

  // ===== VARIABLES D'ÉTAT =====
  EntrepriseYedie? _entrepriseSelectionnee;
  List<EntrepriseYedie> _entreprises = [];
  List<ProduitYedie> _produitsDisponibles = [];
  List<StockProduitYedie> _produitsEnStock = [];
  List<AjustementItemSimple> _ajustementItems = [];
  DateTime? _dateAjustement = DateTime.now();
  bool _isLoading = false;
  bool _isCreating = false;
  String _progressMessage = '';
  double _progressValue = 0.0;

  // ===== DONNÉES UTILISATEUR ET MAGASIN =====
  Map<String, dynamic>? _userData;
  String? _userId;
  String? _userName;
  String? _magasinId;
  String? _nomMagasin;

  @override
  void initState() {
    super.initState();
    _initializeAnimation();
    _initializeUserData();
    _chargerEntreprises();

    if (widget.showEntreeInfo && widget.entreeExistante != null) {
      _preSelectionnerEntrepriseFromEntree();
    }
  }

  void _initializeAnimation() {
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 300),
    );

    _animation = Tween<double>(begin: 1.0, end: 0.0).animate(
        CurvedAnimation(parent: _animationController, curve: Curves.easeInOut));

    _animationController.forward();
  }

  void _initializeUserData() {
    _userData = widget.userData;
    _magasinId = widget.magasinId; // ✅ ASSIGNATION IMMÉDIATE

    if (_userData != null) {
      _userId = _userData!['userId'] ?? _userData!['id'];
      _userName = _userData!['nom'] ?? _userData!['name'] ?? 'Utilisateur';
    }

    print('🏪 Ajustement initialisé pour magasin ID: $_magasinId');

    // ✅ CHARGEMENT ASYNCHRONE DU NOM EN ARRIÈRE-PLAN
    _loadMagasinName();
  }

// 2. NOUVELLE MÉTHODE SÉPARÉE pour charger le nom du magasin
  Future<void> _loadMagasinName() async {
    if (_magasinId != null) {
      try {
        _nomMagasin = await MagasinHelper.getNomMagasin(_magasinId!);
        print('📛 Nom du magasin récupéré: $_nomMagasin');

        if (mounted) {
          setState(() {}); // Rafraîchir l'UI avec le nom
        }
      } catch (e) {
        print('❌ Erreur récupération nom magasin: $e');
        _nomMagasin = 'Magasin $_magasinId';
        if (mounted) {
          setState(() {});
        }
      }
    } else {
      _nomMagasin = 'Magasin Inconnu';
      if (mounted) {
        setState(() {});
      }
    }
  }

  Widget _buildInfoEntreeWidget() {
    final entree = widget.entreeExistante!;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // NOUVEAU : Info magasin en premier
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppColors.orange.withOpacity(0.1),
              borderRadius: BorderRadius.circular(6),
              border: Border.all(color: AppColors.orange.withOpacity(0.3)),
            ),
            child: Row(
              children: [
                Icon(Icons.store, size: 16, color: AppColors.orange),
                const SizedBox(width: 6),
                Text(
                  'Magasin: ${entree.nomMagasin}',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: AppColors.orange,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Informations générales
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  'Code entrée',
                  entree.codeEntree,
                  Icons.qr_code,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoItem(
                  'Numéro facture',
                  entree.numeroFacture ?? 'Non renseigné',
                  Icons.receipt_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  'Fournisseur',
                  entree.fournisseur ?? 'Non renseigné',
                  Icons.person_outline,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoItem(
                  'Date d\'entrée',
                  '${entree.dateEntree.toDate().day.toString().padLeft(2, '0')}/'
                      '${entree.dateEntree.toDate().month.toString().padLeft(2, '0')}/'
                      '${entree.dateEntree.toDate().year}',
                  Icons.calendar_today_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildInfoItem(
                  'Saisi par',
                  entree.saisiePar ?? 'Inconnu',
                  Icons.person_pin_outlined,
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _buildInfoItem(
                  'Nb produits',
                  '${entree.nombreProduits} produit(s)',
                  Icons.inventory_2_outlined,
                ),
              ),
            ],
          ),
          if (entree.commentaire != null && entree.commentaire!.isNotEmpty) ...[
            const SizedBox(height: 12),
            _buildInfoItem(
              'Commentaire',
              entree.commentaire!,
              Icons.comment_outlined,
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildInfoItem(String label, String value, IconData icon) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: Colors.grey.shade600),
            const SizedBox(width: 6),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: Colors.grey.shade700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: Colors.black87,
          ),
        ),
      ],
    );
  }

  bool _isProductAlreadyAdjusted(String nomProduit) {
    // Compter combien d'autres items ont le même produit
    int count = _ajustementItems
        .where((item) => item.selectedProduct == nomProduit)
        .length;
    return count >
        1; // Si plus d'un item a ce produit, alors il est déjà ajusté
  }

  void _preSelectionnerEntrepriseFromEntree() async {
    while (_entreprises.isEmpty && _isLoading) {
      await Future.delayed(const Duration(milliseconds: 100));
    }

    try {
      final entreprise = _entreprises.firstWhere(
        (e) => e.idEntreprise == widget.entreeExistante!.idEntreprise,
      );

      setState(() {
        _entrepriseSelectionnee = entreprise;
      });

      await _chargerProduitsDisponibles();
    } catch (e) {
      _showErrorMessage('Entreprise de l\'entrée non trouvée');
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    _commentairesController.dispose();
    for (var item in _ajustementItems) {
      item.dispose();
    }
    super.dispose();
  }

  void _closePanel() {
    _animationController.reverse().then((_) {
      widget.onClose();
    });
  }

  // ===== CHARGEMENT DES DONNÉES =====
  Future<void> _chargerEntreprises() async {
    setState(() {
      _isLoading = true;
    });

    try {
      QuerySnapshot snapshot = await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      _entreprises = snapshot.docs
          .map((doc) => EntrepriseYedie.fromMap({
                'idEntreprise': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      _entreprises.sort((a, b) => a.nomEntreprise
          .toLowerCase()
          .compareTo(b.nomEntreprise.toLowerCase()));

      setState(() {});
    } catch (e) {
      _showErrorMessage('Erreur lors du chargement des entreprises: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _chargerProduitsDisponibles() async {
    if (_entrepriseSelectionnee == null || _magasinId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Charger tous les produits disponibles
      QuerySnapshot produitSnapshot = await FirebaseFirestore.instance
          .collection('produits_yedie')
          .where('isActif', isEqualTo: true)
          .get();

      _produitsDisponibles = produitSnapshot.docs
          .map((doc) => ProduitYedie.fromMap({
                'idProduit': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      // NOUVEAU : Charger les stocks du magasin spécifique
      QuerySnapshot stockSnapshot = await FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .doc(_entrepriseSelectionnee!.idEntreprise)
          .collection(
              'produits_stock_$_magasinId') // Collection spécifique au magasin
          .get();

      _produitsEnStock = stockSnapshot.docs
          .map((doc) => StockProduitYedie.fromMap({
                'idStock': doc.id,
                ...doc.data() as Map<String, dynamic>,
              }))
          .toList();

      _produitsDisponibles.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));
      _produitsEnStock.sort((a, b) =>
          a.nomProduit.toLowerCase().compareTo(b.nomProduit.toLowerCase()));

      print(
          '📦 Produits en stock chargés pour magasin $_magasinId: ${_produitsEnStock.length}');

      setState(() {});
    } catch (e) {
      print('❌ Erreur chargement produits magasin: $e');
      _showErrorMessage('Erreur lors du chargement des produits: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onEntrepriseSelected(EntrepriseYedie entreprise) {
    setState(() {
      _entrepriseSelectionnee = entreprise;
      for (var item in _ajustementItems) {
        item.dispose();
      }
      _ajustementItems.clear();
    });
    _chargerProduitsDisponibles();
  }

  // ===== GESTION DES AJUSTEMENTS =====
  void _addNewAjustementItem() {
    final item = AjustementItemSimple(
      qtyController: TextEditingController(),
      motifController: TextEditingController(),
    );

    // ✅ ASSIGNATION SÉCURISÉE AVEC FALLBACK
    if (_magasinId != null) {
      final nomMagasin = _nomMagasin ?? 'Magasin $_magasinId';
      item.setMagasin(_magasinId!, nomMagasin);
    }

    setState(() {
      _ajustementItems.add(item);
    });
  }

  void _removeAjustementItem(int index) {
    setState(() {
      final item = _ajustementItems.removeAt(index);
      item.dispose();
    });
  }

  num _getStockActuel(String? nomProduit) {
    if (nomProduit == null) return 0;

    try {
      final stockProduit = _produitsEnStock.firstWhere(
        (stock) => stock.nomProduit == nomProduit,
      );
      return stockProduit.quantiteEnStock;
    } catch (e) {
      return 0;
    }
  }

  String _getUniteProduit(String? nomProduit) {
    if (nomProduit == null) return 'Pièce';

    try {
      final produit = _produitsDisponibles.firstWhere(
        (p) => p.nomProduit == nomProduit,
      );
      return produit.unite ?? 'Pièce';
    } catch (e) {
      return 'Pièce';
    }
  }

  // ===== VALIDATION =====
 // 4. Dans _validateForm(), améliorer la validation :
bool _validateForm() {
  // ✅ VALIDATION ROBUSTE AVEC MESSAGES CLAIRS
  if (_magasinId == null || _magasinId!.isEmpty) {
    _showErrorMessage('Erreur: Aucun magasin spécifié pour l\'ajustement');
    return false;
  }

  if (_entrepriseSelectionnee == null) {
    _showErrorMessage('Veuillez sélectionner une entreprise');
    return false;
  }

  if (_ajustementItems.isEmpty) {
    _showErrorMessage('Veuillez ajouter au moins un ajustement');
    return false;
  }

  // Reste de la validation...
  for (int i = 0; i < _ajustementItems.length; i++) {
    final item = _ajustementItems[i];

    if (!item.isValid) {
      _showErrorMessage(
          'Veuillez compléter correctement l\'ajustement ligne ${i + 1}');
      return false;
    }

    if (item.stockResultant < 0) {
      _showErrorMessage(
          'L\'ajustement ligne ${i + 1} génère un stock négatif (${item.stockResultant})');
      return false;
    }
  }

  return true;
}


  Future<void> _saveAjustements() async {
    if (!_validateForm()) return;

 setState(() {
    _isCreating = true;
    _progressValue = 0.0;
    _progressMessage = 'Initialisation...';
  });

  try {
    // ✅ DOUBLE VÉRIFICATION AVEC FALLBACK
    final magasinId = _magasinId ?? widget.magasinId;
    final nomMagasin = _nomMagasin ?? 'Magasin $magasinId';

    if (magasinId == null || magasinId.isEmpty) {
      throw Exception('Informations du magasin manquantes pour l\'ajustement');
    }

    _updateProgress('Préparation des ajustements pour $nomMagasin...', 0.1);
    

      // Créer la liste des produits ajustés pour le nouveau format avec magasin
      List<Map<String, dynamic>> produitsAjustesData = [];

      for (int i = 0; i < _ajustementItems.length; i++) {
        final item = _ajustementItems[i];

        _updateProgress(
            'Préparation ajustement ${i + 1}/${_ajustementItems.length}...',
            0.3 + (i * 0.2 / _ajustementItems.length));

        final produit = _produitsDisponibles.firstWhere(
          (p) => p.nomProduit == item.selectedProduct,
        );

        final quantiteAjustement = num.tryParse(item.qtyController.text) ?? 0;

        // Créer la map du produit ajusté avec informations magasin
        final mapProduitAjuste = item.toAjustementMap(
          idProduit: produit.idProduit,
          marque: produit.marque,
          modele: produit.modele,
          categorieNom: produit.categorieNom,
          imageUrl: produit.imageUrl,
          description: produit.description,
        );

        if (mapProduitAjuste != null) {
          // NOUVEAU : Ajouter les informations du magasin
          mapProduitAjuste['idMagasin'] = _magasinId!;
          mapProduitAjuste['nomMagasin'] = _nomMagasin!;
          produitsAjustesData.add(mapProduitAjuste);
        }
      }

      _updateProgress('Création de l\'ajustement consolidé...', 0.6);

      // Créer l'ajustement consolidé selon l'origine avec contexte magasin
      AjustementClasses.AjustementStockYedie ajustementConsolide;

      if (widget.showEntreeInfo && widget.entreeExistante != null) {
        // Ajustement basé sur une entrée - vérifier que l'entrée est du même magasin
        if (widget.entreeExistante!.idMagasin != _magasinId) {
          throw Exception(
              'L\'entrée sélectionnée n\'appartient pas au magasin $_nomMagasin');
        }

        ajustementConsolide =
            AjustementClasses.AjustementStockYedie.creerAjustementDepuisEntree(
          entreeStock: widget.entreeExistante!,
          produitsAjustesData: produitsAjustesData,
          ajustePar: _userName,
          ajusteParId: _userId,
          commentaire: _commentairesController.text.trim().isEmpty
              ? null
              : _commentairesController.text.trim(),
          motifGeneral:
              'Ajustement basé sur le bon d\'entrée ${widget.entreeExistante!.codeEntree} - Magasin $_nomMagasin',
        );
      } else {
        // Ajustement manuel avec contexte magasin
        ajustementConsolide =
            AjustementClasses.AjustementStockYedie.creerAjustementManuel(
          idEntreprise: _entrepriseSelectionnee!.idEntreprise,
          nomEntreprise: _entrepriseSelectionnee!.nomEntreprise,
          idMagasin: _magasinId!, // NOUVEAU
          nomMagasin: _nomMagasin!, // NOUVEAU
          produitsAjustesData: produitsAjustesData,
          ajustePar: _userName,
          ajusteParId: _userId,
          commentaire: _commentairesController.text.trim().isEmpty
              ? null
              : _commentairesController.text.trim(),
          motifGeneral:
              'Ajustement manuel - ${_ajustementItems.length} produit(s) - Magasin $_nomMagasin',
        );
      }

      _updateProgress('Enregistrement dans la base de données...', 0.8);

      final batch = FirebaseFirestore.instance.batch();

      // Enregistrer l'ajustement consolidé
      final ajustementRef = FirebaseFirestore.instance
          .collection('entreprises_yedie')
          .doc(_entrepriseSelectionnee!.idEntreprise)
          .collection('ajustements')
          .doc(ajustementConsolide.idAjustement);

      batch.set(ajustementRef, ajustementConsolide.toMap());

      // NOUVEAU : Mettre à jour les stocks dans la collection spécifique du magasin
      for (var produitAjuste in produitsAjustesData) {
        final stockRef = FirebaseFirestore.instance
            .collection('entreprises_yedie')
            .doc(_entrepriseSelectionnee!.idEntreprise)
            .collection(
                'produits_stock_$_magasinId') // Collection spécifique au magasin
            .doc(produitAjuste['idProduit']);

        batch.update(stockRef, {
          'quantiteEnStock': produitAjuste['quantiteApres'],
          'statut': produitAjuste['quantiteApres'] > 0 ? 'en_stock' : 'rupture',
          'lastModified': Timestamp.now(),
          'lastAjustementDate': Timestamp.now(),
          'lastAjustementCode': ajustementConsolide.codeAjustement,
          'lastAjustementMagasin': _nomMagasin!, // NOUVEAU
        });
      }

      // Mettre à jour le document du bon d'entrée si applicable
      if (widget.showEntreeInfo && widget.entreeExistante != null) {
        final entreeRef = FirebaseFirestore.instance
            .collection('entreprises_yedie')
            .doc(_entrepriseSelectionnee!.idEntreprise)
            .collection('entrees')
            .doc(widget.entreeExistante!.idEntree);

        batch.update(entreeRef, {
          'hasAdjustments': true,
          'lastAjustementDate': Timestamp.now(),
          'lastAjustementCode': ajustementConsolide.codeAjustement,
          'lastAjustementMagasin': _nomMagasin!, // NOUVEAU
          'adjustmentCodes':
              FieldValue.arrayUnion([ajustementConsolide.codeAjustement]),
        });
      }

      _updateProgress('Finalisation...', 0.9);
      await batch.commit();

      _updateProgress('Terminé!', 1.0);

      // Callback avec l'ajustement créé
      if (widget.onAjustementCreated != null) {
        widget.onAjustementCreated!(ajustementConsolide);
      }

      _resetForm();
      _showSuccessMessage(
          'Ajustement créé avec succès pour $_nomMagasin: ${ajustementConsolide.nombreProduitsAjustes} produit(s) ajusté(s)');

      print(
          '✅ Ajustement créé: ${ajustementConsolide.codeAjustement} - Magasin: $_nomMagasin');

      Future.delayed(const Duration(seconds: 1), () {
        _closePanel();
      });
    } catch (e) {
      print('❌ Erreur création ajustement: $e');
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

  // ===== UTILITAIRES =====
  void _updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _progressMessage = message;
        _progressValue = progress;
      });
    }
  }

  void _resetForm() {
    _commentairesController.clear();
    _dateAjustement = DateTime.now();

    for (var item in _ajustementItems) {
      item.dispose();
    }
    _ajustementItems.clear();

    setState(() {});
  }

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
  } // ===== HEADER FIXE AVEC CONTEXTE MAGASIN =====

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
          // Dans la méthode _buildFixedHeader(), remplacez le Row existant par celui-ci :

          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  _isCreating ? Icons.hourglass_empty : Icons.tune,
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
                      _isCreating
                          ? 'AJUSTEMENT EN COURS...'
                          : 'AJUSTEMENT DE STOCK',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _isCreating
                          ? _progressMessage
                          : widget.showEntreeInfo
                              ? 'Ajustement basé sur une entrée'
                              : 'Correction et ajustement des stocks',
                      style: TextStyle(
                        fontSize: 14,
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                  ],
                ),
              ),
              // ✅ NOUVEAU : Bouton de fermeture
              IconButton(
                onPressed: _isCreating ? null : _closePanel,
                icon: const Icon(Icons.close, color: Colors.white, size: 24),
                tooltip: 'Fermer',
                style: IconButton.styleFrom(
                  backgroundColor: Colors.white.withOpacity(0.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                  padding: const EdgeInsets.all(8),
                ),
              ),
            ],
          ),
          if (_isCreating) ...[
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
    Widget? trailing,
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
              border: Border(
                bottom: BorderSide(color: Colors.grey.shade200),
              ),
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
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 16,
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

  Widget _buildResumeAjustements() {
    if (_ajustementItems.isEmpty) {
      return const SizedBox.shrink();
    }

    int validAjustements =
        _ajustementItems.where((item) => item.isValid).length;
    int totalAjustements = _ajustementItems.length;

    return Container(
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(top: 16),
      decoration: BoxDecoration(
        color: validAjustements == totalAjustements
            ? Colors.green.shade50
            : Colors.orange.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(
          color: validAjustements == totalAjustements
              ? Colors.green.shade200
              : Colors.orange.shade200,
        ),
      ),
      child: Row(
        children: [
          Icon(
            validAjustements == totalAjustements
                ? Icons.check_circle_outline
                : Icons.warning_amber_outlined,
            color: validAjustements == totalAjustements
                ? Colors.green
                : Colors.orange,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              validAjustements == totalAjustements
                  ? '$totalAjustements ajustement(s) prêt(s) pour $_nomMagasin'
                  : '$validAjustements/$totalAjustements ajustement(s) valide(s)',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: validAjustements == totalAjustements
                    ? Colors.green.shade700
                    : Colors.orange.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildProduitsEntreeWidget() {
    final produits = widget.entreeExistante!.produits;

    return Container(
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        children: [
          // En-tête du tableau avec info magasin
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(8),
                topRight: Radius.circular(8),
              ),
            ),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(Icons.store, size: 16, color: AppColors.orange),
                    const SizedBox(width: 6),
                    Text(
                      'Stocks actuels dans $_nomMagasin',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: AppColors.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Expanded(
                        flex: 3,
                        child: Text('Produit',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                    const Expanded(
                        flex: 2,
                        child: Text('Quantité avant',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                    const Expanded(
                        flex: 2,
                        child: Text('Quantité entrée',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                    const Expanded(
                        flex: 2,
                        child: Text('Stock actuel',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 12))),
                  ],
                ),
              ],
            ),
          ),
          // Liste des produits
          ...List.generate(produits.length, (index) {
            final produit = produits[index];
            final stockActuel = _getStockActuel(produit['nomProduit']);

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                border: Border(
                  bottom: BorderSide(
                    color: index < produits.length - 1
                        ? Colors.grey.shade200
                        : Colors.transparent,
                  ),
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    flex: 3,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          produit['nomProduit'] ?? 'Produit inconnu',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        if (produit['marque'] != null) ...[
                          const SizedBox(height: 2),
                          Text(
                            produit['marque'],
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Text(
                      '${produit['quantiteAvant']?.toStringAsFixed(0) ?? '0'} ${produit['unite'] ?? ''}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${produit['quantite']?.toStringAsFixed(0) ?? '0'} ${produit['unite'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.green,
                        ),
                      ),
                    ),
                  ),
                  Expanded(
                    flex: 2,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${stockActuel.toStringAsFixed(0)} ${produit['unite'] ?? ''}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Positioned(
          top: 0,
          bottom: 0,
          right: 0,
          width: MediaQuery.of(context).size.width * 0.6,
          child: Transform.translate(
            offset: Offset(
              MediaQuery.of(context).size.width * 0.6 * _animation.value,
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
                            // Section sélection d'entreprise
                            if (_isLoading && _entreprises.isEmpty)
                              Center(
                                child: CircularProgressIndicator(
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                      AppColors.orange),
                                ),
                              )
                            else
                              IgnorePointer(
                                ignoring: widget.showEntreeInfo,
                                child: Opacity(
                                  opacity: widget.showEntreeInfo ? 0.6 : 1.0,
                                  child: WidgetSelectionEntreprise(
                                    entreprises: _entreprises,
                                    selectedEntrepriseId:
                                        _entrepriseSelectionnee?.idEntreprise,
                                    onEntrepriseSelected: _onEntrepriseSelected,
                                    primaryColor: AppColors.orange,
                                    backgroundColor: Colors.white,
                                    borderRadius: 12.0,
                                    padding: const EdgeInsets.all(16.0),
                                    initialVisibleCount: 3,
                                    enableSearch: true,
                                    searchHint: 'Rechercher une entreprise...',
                                    emptyMessage: 'Aucune entreprise trouvée',
                                    itemHeight: 80.0,
                                    showCountryFlag: true,
                                    showExpandButton: true,
                                    showOnlyActive: true,
                                    showContractStatus: true,
                                    showProductCount: true,
                                  ),
                                ),
                              ),
                            SizedBox(height: 24),
                            // Section informations du bon d'entrée
                            if (widget.showEntreeInfo &&
                                widget.entreeExistante != null) ...[
                              const SizedBox(height: 24),
                              _buildSection(
                                title: 'Informations du bon d\'entrée',
                                icon: Icons.receipt_long_outlined,
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppColors.orange.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color:
                                            AppColors.orange.withOpacity(0.3)),
                                  ),
                                  child: Text(
                                    'Bon: ${widget.entreeExistante!.codeEntree}',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.orange,
                                    ),
                                  ),
                                ),
                                children: [
                                  _buildInfoEntreeWidget(),
                                ],
                              ),
                            ],

                            // Section produits du bon d'entrée
                            if (widget.showEntreeInfo &&
                                widget.entreeExistante != null) ...[
                              const SizedBox(height: 24),
                              _buildSection(
                                title:
                                    'Produits du bon d\'entrée - $_nomMagasin',
                                icon: Icons.inventory_2_outlined,
                                trailing: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.green.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                        color: Colors.green.withOpacity(0.3)),
                                  ),
                                  child: Text(
                                    '${widget.entreeExistante!.nombreProduits} produit(s)',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.green,
                                    ),
                                  ),
                                ),
                                children: [
                                  _buildProduitsEntreeWidget(),
                                ],
                              ),
                            ],

                            const SizedBox(height: 24),

                            // Section ajustements pour le magasin
                            if (_entrepriseSelectionnee != null)
                              _buildSection(
                                title: 'Ajustements pour $_nomMagasin',
                                icon: Icons.tune,
                                trailing: _ajustementItems.isNotEmpty
                                    ? Container(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 12, vertical: 6),
                                        decoration: BoxDecoration(
                                          color:
                                              AppColors.orange.withOpacity(0.1),
                                          borderRadius:
                                              BorderRadius.circular(12),
                                          border: Border.all(
                                            color: AppColors.orange
                                                .withOpacity(0.2),
                                            width: 1,
                                          ),
                                        ),
                                        child: Text(
                                          '${_ajustementItems.length} ajustement(s)',
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.orange,
                                          ),
                                        ),
                                      )
                                    : null,
                                children: [
                                  Container(
                                    margin: const EdgeInsets.only(bottom: 16),
                                    child: ElevatedButton.icon(
                                      onPressed: _entrepriseSelectionnee != null
                                          ? _addNewAjustementItem
                                          : null,
                                      icon: const Icon(Icons.add,
                                          color: Colors.white),
                                      label: const Text(
                                        "Ajouter un ajustement",
                                        style: TextStyle(color: Colors.white),
                                      ),
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor:
                                            _entrepriseSelectionnee != null
                                                ? AppColors.orange
                                                : Colors.grey.shade400,
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 16,
                                          vertical: 12,
                                        ),
                                        shape: RoundedRectangleBorder(
                                          borderRadius:
                                              BorderRadius.circular(8),
                                        ),
                                      ),
                                    ),
                                  ),
                                  if (_ajustementItems.isEmpty)
                                    Center(
                                      child: Text(
                                        "Aucun ajustement ajouté pour $_nomMagasin",
                                        style: TextStyle(
                                            color: Colors.grey.shade600),
                                      ),
                                    )
                                  else
                                    ...List.generate(_ajustementItems.length,
                                        (index) {
                                      final item = _ajustementItems[index];
                                      return Container(
                                        margin:
                                            const EdgeInsets.only(bottom: 8),
                                        child: ModelAjustementStockResponsive(
                                          selectedProduct: item.selectedProduct,
                                          availableProducts:
                                              _produitsDisponibles
                                                  .map((p) => p.nomProduit)
                                                  .toList(),
                                          onProductSelected: (product) {
                                            if (_entrepriseSelectionnee == null)
                                              return;

                                            // Vérification des doublons
                                            bool isDuplicate = false;
                                            int duplicateIndex = -1;

                                            for (int i = 0;
                                                i < _ajustementItems.length;
                                                i++) {
                                              var otherItem =
                                                  _ajustementItems[i];
                                              if (otherItem != item &&
                                                  otherItem.selectedProduct ==
                                                      product) {
                                                isDuplicate = true;
                                                duplicateIndex = i + 1;
                                                break;
                                              }
                                            }

                                            if (isDuplicate) {
                                              _showErrorMessage(
                                                  'Ce produit est déjà présent dans l\'ajustement ligne $duplicateIndex. '
                                                  'Chaque produit ne peut être ajusté qu\'une seule fois.');
                                              return;
                                            }

                                            setState(() {
                                              item.selectedProduct = product;
                                              if (product != null) {
                                                item.unitType =
                                                    _getUniteProduit(product);
                                                item.currentStock =
                                                    _getStockActuel(product);
                                                item.isAlreadyAdjusted =
                                                    _isProductAlreadyAdjusted(
                                                        product);
                                              }
                                            });
                                          },
                                          unitType: item.unitType,
                                          currentStock: item.currentStock,
                                          isAlreadyAdjusted:
                                              item.isAlreadyAdjusted,
                                          qtyController: item.qtyController,
                                          motifController: item.motifController,
                                          typeAjustement: item.typeAjustement,
                                          onTypeChanged: (type) {
                                            setState(() {
                                              item.typeAjustement = type;
                                            });
                                          },
                                          onDelete: () =>
                                              _removeAjustementItem(index),
                                          onChanged: () {
                                            setState(() {});
                                          },
                                          primaryColor: AppColors.orange,
                                          showPreview: true,
                                        ),
                                      );
                                    }),
                                  _buildResumeAjustements(),
                                ],
                              ),

                            if (_entrepriseSelectionnee == null) ...[
                              const SizedBox(height: 24),
                              Container(
                                padding: const EdgeInsets.all(20),
                                decoration: BoxDecoration(
                                  color: Colors.blue.shade50,
                                  borderRadius: BorderRadius.circular(12),
                                  border:
                                      Border.all(color: Colors.blue.shade200),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.info_outline,
                                      size: 48,
                                      color: Colors.blue.shade600,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Sélectionnez une entreprise pour $_nomMagasin',
                                      style: TextStyle(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blue.shade800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],

                            const SizedBox(height: 40),

                            // Boutons d'action
                            Row(
                              children: [
                                Expanded(
                                  child: Container(
                                    height: 56,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      color: Colors.grey.shade300,
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap: _isCreating ? null : _closePanel,
                                        child: const Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            Icon(Icons.close,
                                                color: Colors.white, size: 24),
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
                                      gradient:
                                          _entrepriseSelectionnee != null &&
                                                  !_isCreating
                                              ? LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    AppColors.orange,
                                                    AppColors.orange
                                                        .withOpacity(0.8),
                                                  ],
                                                )
                                              : null,
                                      color: _entrepriseSelectionnee == null ||
                                              _isCreating
                                          ? Colors.grey.shade400
                                          : null,
                                    ),
                                    child: Material(
                                      color: Colors.transparent,
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(12),
                                        onTap:
                                            _entrepriseSelectionnee != null &&
                                                    !_isCreating
                                                ? _saveAjustements
                                                : null,
                                        child: Row(
                                          mainAxisAlignment:
                                              MainAxisAlignment.center,
                                          children: [
                                            if (_isCreating) ...[
                                              const SizedBox(
                                                width: 20,
                                                height: 20,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                  valueColor:
                                                      AlwaysStoppedAnimation<
                                                          Color>(Colors.white),
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                            ] else ...[
                                              const Icon(
                                                Icons.tune,
                                                color: Colors.white,
                                                size: 24,
                                              ),
                                              const SizedBox(width: 12),
                                            ],
                                            Text(
                                              _isCreating
                                                  ? 'AJUSTEMENT...'
                                                  : 'AJUSTER - $_nomMagasin',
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
