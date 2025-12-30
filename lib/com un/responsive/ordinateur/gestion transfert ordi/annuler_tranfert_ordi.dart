import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/scheduler.dart';

class AlertAnnulationTransfert {
  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    required Map<String, dynamic> transfert,
    required String nomUtilisateur,
    required String typeAnnulation, // 'entrant_attente', 'sortant_attente', 'realise'
  }) async {
    final dynamic result = await showDialog<dynamic>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => _AlertAnnulationTransfertWidget(
        transfert: transfert,
        nomUtilisateur: nomUtilisateur,
        typeAnnulation: typeAnnulation,
      ),
    );

    // Conversion sécurisée du résultat
    if (result == null) return null;

    if (result is Map<String, dynamic>) {
      return result;
    } else if (result is Map) {
      // Conversion de Map<dynamic, dynamic> vers Map<String, dynamic>
      final Map<String, dynamic> convertedResult = <String, dynamic>{};
      result.forEach((key, value) {
        if (key != null) {
          convertedResult[key.toString()] = value;
        }
      });
      return convertedResult;
    }

    // Si le type n'est pas reconnu, retourner null
    return null;
  }
}

class _AlertAnnulationTransfertWidget extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final String nomUtilisateur;
  final String typeAnnulation;

  const _AlertAnnulationTransfertWidget({
    required this.transfert,
    required this.nomUtilisateur,
    required this.typeAnnulation,
  });

  @override
  State<_AlertAnnulationTransfertWidget> createState() => _AlertAnnulationTransfertWidgetState();
}

class _AlertAnnulationTransfertWidgetState extends State<_AlertAnnulationTransfertWidget>
    with TickerProviderStateMixin {
  late AnimationController _scaleController;
  late AnimationController _pulseController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _pulseAnimation;
  
  final TextEditingController _motifController = TextEditingController();
  final FocusNode _motifFocusNode = FocusNode();
  String _errorMessage = '';
  bool _isValid = false;

  // Configuration selon le type d'annulation
  late Map<String, dynamic> _config;

  @override
  void initState() {
    super.initState();
    
    _initializeConfig();
    
    // Animation d'apparition
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.elasticOut,
    );

    // Animation de pulsation pour l'icône
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulseController,
      curve: Curves.easeInOut,
    ));

    // Écouter les changements du champ de texte
    _motifController.addListener(_validateInput);

    // Démarrer les animations
    _scaleController.forward();
    _pulseController.repeat(reverse: true);
  }

  void _initializeConfig() {
    switch (widget.typeAnnulation) {
      case 'entrant_attente':
        _config = {
          'titre': 'REJETER LE TRANSFERT',
          'sousTitre': 'Ce transfert sera marqué comme rejeté',
          'couleurPrimaire': Colors.red,
          'couleurSecondaire': Colors.red.withOpacity(0.8),
          'icone': Icons.block,
          'motifLabel': 'Motif du rejet *',
          'motifHint': 'Ex: Produits non conformes, stock suffisant, erreur de commande...',
          'impactText': 'Le transfert sera rejeté et l\'expéditeur en sera informé. Aucun stock ne sera modifié.',
          'boutonText': 'REJETER',
          'impactIcon': Icons.info_outline,
          'impactColor': Colors.orange,
          'actionKey': 'motifRejet',
          'actionLabel': 'rejete',
          'minLength': 5, // Plus souple pour un rejet
        };
        break;
        
      case 'sortant_attente':
        _config = {
          'titre': 'ANNULER LE TRANSFERT',
          'sousTitre': 'Ce transfert en attente sera annulé',
          'couleurPrimaire': Colors.orange,
          'couleurSecondaire': Colors.orange.withOpacity(0.8),
          'icone': Icons.cancel_outlined,
          'motifLabel': 'Motif d\'annulation *',
          'motifHint': 'Ex: Erreur de saisie, changement de priorité, stock modifié...',
          'impactText': 'Le transfert sera annulé et retiré de la liste d\'attente. Aucun stock ne sera modifié.',
          'boutonText': 'ANNULER',
          'impactIcon': Icons.info_outline,
          'impactColor': Colors.blue,
          'actionKey': 'motifAnnulation',
          'actionLabel': 'annule',
          'minLength': 5, // Plus souple pour une annulation simple
        };
        break;
        
      case 'realise':
      default:
        _config = {
          'titre': 'ANNULER LE TRANSFERT',
          'sousTitre': 'Cette action restaurera les stocks',
          'couleurPrimaire': Colors.red,
          'couleurSecondaire': Colors.red.withOpacity(0.8),
          'icone': Icons.cancel_outlined,
          'motifLabel': 'Motif d\'annulation *',
          'motifHint': 'Ex: Erreur de transfert, problème qualité, retour produits...',
          'impactText': 'Les stocks seront restaurés dans le magasin source. Cette action est irréversible.',
          'boutonText': 'CONFIRMER',
          'impactIcon': Icons.warning_amber_outlined,
          'impactColor': Colors.red,
          'actionKey': 'motifAnnulation',
          'actionLabel': 'annule',
          'minLength': 10, // Plus strict pour les transferts réalisés
        };
        break;
    }
  }

  @override
  void dispose() {
    _scaleController.dispose();
    _pulseController.dispose();
    _motifController.dispose();
    _motifFocusNode.dispose();
    super.dispose();
  }

  void _validateInput() {
    final text = _motifController.text.trim();
    final minLength = _config['minLength'] as int;
    
    setState(() {
      if (text.isEmpty) {
        _errorMessage = 'Le motif est obligatoire';
        _isValid = false;
      } else if (text.length < minLength) {
        _errorMessage = 'Le motif doit contenir au moins $minLength caractères';
        _isValid = false;
      } else {
        _errorMessage = '';
        _isValid = true;
      }
    });
  }

  void _confirmerAction() {
    if (!_isValid) {
      _motifFocusNode.requestFocus();
      return;
    }

    // Créer explicitement une Map<String, dynamic> pour éviter les erreurs de type
    final String actionKey = _config['actionKey'].toString();
    final String actionLabel = _config['actionLabel'].toString();
    
    final Map<String, dynamic> result = <String, dynamic>{
      'confirmed': true,
      'typeAnnulation': widget.typeAnnulation,
    };
    
    // Ajouter les clés dynamiques de manière sécurisée
    result[actionKey] = _motifController.text.trim();
    result['${actionLabel}Par'] = widget.nomUtilisateur;

    // Navigation sécurisée avec WidgetsBinding
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && Navigator.of(context).canPop()) {
        Navigator.of(context).pop(result);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    final screenHeight = MediaQuery.of(context).size.height;
    final isDesktop = screenWidth > 1024;
    final dialogWidth = isDesktop ? 480.0 : screenWidth * 0.9;

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        child: Container(
          width: dialogWidth,
          constraints: BoxConstraints(
            maxWidth: 480,
            maxHeight: screenHeight * 0.85, // Augmenté pour plus d'espace
            minHeight: 400, // Hauteur minimale pour assurer la visibilité
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.25),
                blurRadius: 15,
                spreadRadius: 3,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // En-tête coloré avec animation
              _buildHeader(),
              
              // Contenu principal avec défilement
              Expanded(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: _buildContent(),
                ),
              ),
              
              // Boutons d'action - TOUJOURS VISIBLES
              Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.only(
                    bottomLeft: Radius.circular(20),
                    bottomRight: Radius.circular(20),
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 5,
                      offset: const Offset(0, -2),
                    ),
                  ],
                ),
                child: _buildActions(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            _config['couleurPrimaire'],
            _config['couleurSecondaire'],
          ],
        ),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(20),
          topRight: Radius.circular(20),
        ),
      ),
      child: Column(
        children: [
          // Icône animée avec pulsation
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.3),
                        blurRadius: 10,
                        spreadRadius: 3,
                      ),
                    ],
                  ),
                  child: Icon(
                    _config['icone'],
                    size: 30,
                    color: Colors.white,
                  ),
                ),
              );
            },
          ),
          
          const SizedBox(height: 12),
          
          // Titre principal
          Text(
            _config['titre'],
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: 0.5,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 6),
          
          // Sous-titre
          Text(
            _config['sousTitre'],
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;
    final List<dynamic> produits = widget.transfert['produits'] ?? [];
    final double totalTransfert = (widget.transfert['totalTransfert'] ?? 0).toDouble();

    return Padding(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Carte du transfert
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _config['couleurPrimaire'].withOpacity(0.1),
                  _config['couleurPrimaire'].withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: _config['couleurPrimaire'].withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // En-tête avec ID et date
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: _config['couleurPrimaire'].withOpacity(0.2),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        Icons.swap_horiz,
                        color: _config['couleurPrimaire'],
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ID: ${widget.transfert['id'] ?? 'N/A'}',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: _config['couleurPrimaire'],
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Date: ${dateTransfert != null ? DateFormat('dd/MM/yyyy à HH:mm').format(dateTransfert.toDate()) : 'N/A'}',
                            style: TextStyle(
                              fontSize: 12,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 12),
                
                // Magasins
                Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Source:',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.transfert['magasinSourceNom'] ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(Icons.arrow_forward, color: Colors.grey.shade400, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Destination:',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey.shade600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            widget.transfert['magasinDestinationNom'] ?? 'N/A',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                if (widget.transfert['utilisateurNom'] != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        size: 14,
                        color: Colors.grey.shade600,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        'Créé par: ${widget.transfert['utilisateurNom']}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ],
                
                // Badge de statut
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: _getBadgeColor(),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    _getBadgeText(),
                    style: const TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Statistiques du transfert
          Row(
            children: [
              // Nombre de produits
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.blue.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.blue.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        color: Colors.blue,
                        size: 20,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${produits.length}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                      Text(
                        'Produit${produits.length > 1 ? 's' : ''}',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.blue.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(width: 10),
              
              // Montant total
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: Colors.green.withOpacity(0.3),
                    ),
                  ),
                  child: Column(
                    children: [
                      const Icon(
                        Icons.account_balance_wallet,
                        color: Colors.green,
                        size: 20,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        '${totalTransfert.toStringAsFixed(0)}',
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.green,
                        ),
                      ),
                      Text(
                        'CFA',
                        style: TextStyle(
                          fontSize: 10,
                          color: Colors.green.shade600,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Champ motif
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _config['motifLabel'],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey.shade800,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: _errorMessage.isNotEmpty ? Colors.red : Colors.grey.shade300,
                    width: _errorMessage.isNotEmpty ? 1.5 : 1,
                  ),
                ),
                child: TextField(
                  controller: _motifController,
                  focusNode: _motifFocusNode,
                  maxLines: 3,
                  decoration: InputDecoration(
                    hintText: _config['motifHint'],
                    hintStyle: TextStyle(
                      color: Colors.grey.shade500,
                      fontSize: 13,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(12),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Icon(
                        Icons.edit_note,
                        color: Colors.grey.shade600,
                        size: 20,
                      ),
                    ),
                  ),
                  style: const TextStyle(
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
              ),
              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 14,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _errorMessage,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 8),
              Text(
                'Minimum ${_config['minLength']} caractères requis',
                style: TextStyle(
                  fontSize: 11,
                  color: Colors.grey.shade600,
                ),
              ),
            ],
          ),
          
          const SizedBox(height: 16),
          
          // Avertissement sur l'impact
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: _config['impactColor'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _config['impactColor'].withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  _config['impactIcon'],
                  color: _config['impactColor'],
                  size: 18,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Impact de l\'action',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: _config['impactColor'].withOpacity(0.8),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        _config['impactText'],
                        style: TextStyle(
                          fontSize: 11,
                          color: _config['impactColor'].withOpacity(0.7),
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          // Espacement supplémentaire pour éviter que les boutons cachent le contenu
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildActions() {
    return SafeArea(
      minimum: const EdgeInsets.all(20),
      child: Row(
        children: [
          // Bouton Annuler - TOUJOURS VISIBLE
          Expanded(
            child: Container(
              height: 48, // Hauteur légèrement augmentée
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: Colors.grey.shade300, width: 1.5),
                color: Colors.white,
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: () {
                    // Créer une Map typée explicitement
                    final Map<String, dynamic> result = <String, dynamic>{
                      'confirmed': false
                    };
                    
                    // Navigation sécurisée
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && Navigator.of(context).canPop()) {
                        Navigator.of(context).pop(result);
                      }
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.close_rounded,
                          color: Colors.grey.shade600,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'ANNULER',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Colors.grey.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          const SizedBox(width: 12),
          
          // Bouton Confirmer/Rejeter - TOUJOURS VISIBLE ET FONCTIONNEL
          Expanded(
            child: Container(
              height: 48, // Hauteur légèrement augmentée
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _isValid 
                      ? [_config['couleurPrimaire'], _config['couleurSecondaire']]
                      : [Colors.red.shade400, Colors.red.shade500],
                ),
                borderRadius: BorderRadius.circular(10),
                boxShadow: _isValid ? [
                  BoxShadow(
                    color: _config['couleurPrimaire'].withOpacity(0.4),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ] : [],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(10),
                  onTap: _isValid ? _confirmerAction : () {
                    // Si pas valide, focus sur le champ de texte et afficher l'erreur
                    _motifFocusNode.requestFocus();
                    if (_motifController.text.trim().isEmpty) {
                      setState(() {
                        _errorMessage = 'Le motif est obligatoire';
                      });
                    }
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _config['icone'],
                          color: Colors.white,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          _config['boutonText'],
                          style: const TextStyle(
                            fontSize: 14,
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
      ),
    );
  }

  Color _getBadgeColor() {
    switch (widget.typeAnnulation) {
      case 'entrant_attente':
        return Colors.orange;
      case 'sortant_attente':
        return Colors.blue;
      case 'realise':
      default:
        return Colors.grey;
    }
  }

  String _getBadgeText() {
    switch (widget.typeAnnulation) {
      case 'entrant_attente':
        return 'EN ATTENTE - ENTRANT';
      case 'sortant_attente':
        return 'EN ATTENTE - SORTANT';
      case 'realise':
      default:
        return 'RÉALISÉ';
    }
  }
}