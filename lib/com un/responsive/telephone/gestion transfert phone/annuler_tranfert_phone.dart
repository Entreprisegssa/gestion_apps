import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:flutter/scheduler.dart';

class AnnulerTransfertPhone {
  static Future<Map<String, dynamic>?> show({
    required BuildContext context,
    required Map<String, dynamic> transfert,
    required String nomUtilisateur,
    required String typeAnnulation, // 'entrant_attente', 'sortant_attente', 'realise'
  }) async {
    final dynamic result = await showDialog<dynamic>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) => _AnnulerTransfertPhoneWidget(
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
      final Map<String, dynamic> convertedResult = <String, dynamic>{};
      result.forEach((key, value) {
        if (key != null) {
          convertedResult[key.toString()] = value;
        }
      });
      return convertedResult;
    }

    return null;
  }
}

class _AnnulerTransfertPhoneWidget extends StatefulWidget {
  final Map<String, dynamic> transfert;
  final String nomUtilisateur;
  final String typeAnnulation;

  const _AnnulerTransfertPhoneWidget({
    required this.transfert,
    required this.nomUtilisateur,
    required this.typeAnnulation,
  });

  @override
  State<_AnnulerTransfertPhoneWidget> createState() => _AnnulerTransfertPhoneWidgetState();
}

class _AnnulerTransfertPhoneWidgetState extends State<_AnnulerTransfertPhoneWidget>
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
      duration: const Duration(milliseconds: 250),
      vsync: this,
    );
    _scaleAnimation = CurvedAnimation(
      parent: _scaleController,
      curve: Curves.easeOutBack,
    );

    // Animation de pulsation pour l'icône
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );
    _pulseAnimation = Tween<double>(
      begin: 1.0,
      end: 1.15,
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
          'titre': 'Rejeter le transfert',
          'sousTitre': 'Transfert marqué comme rejeté',
          'couleurPrimaire': Colors.red,
          'couleurSecondaire': Colors.red.withOpacity(0.8),
          'icone': Icons.block,
          'motifLabel': 'Motif du rejet',
          'motifHint': 'Ex: Produits non conformes...',
          'impactText': 'Le transfert sera rejeté définitivement',
          'boutonText': 'REJETER',
          'actionKey': 'motifRejet',
          'actionLabel': 'rejete',
          'minLength': 5,
        };
        break;
        
      case 'sortant_attente':
        _config = {
          'titre': 'Annuler le transfert',
          'sousTitre': 'Transfert retiré de la liste',
          'couleurPrimaire': Colors.orange,
          'couleurSecondaire': Colors.orange.withOpacity(0.8),
          'icone': Icons.cancel_outlined,
          'motifLabel': 'Motif d\'annulation',
          'motifHint': 'Ex: Erreur de saisie...',
          'impactText': 'Le transfert sera retiré de l\'attente',
          'boutonText': 'ANNULER',
          'actionKey': 'motifAnnulation',
          'actionLabel': 'annule',
          'minLength': 5,
        };
        break;
        
      case 'realise':
      default:
        _config = {
          'titre': 'Annuler le transfert',
          'sousTitre': 'Les stocks seront restaurés',
          'couleurPrimaire': Colors.red,
          'couleurSecondaire': Colors.red.withOpacity(0.8),
          'icone': Icons.cancel_outlined,
          'motifLabel': 'Motif d\'annulation',
          'motifHint': 'Ex: Erreur de transfert...',
          'impactText': 'Action irréversible - Stocks restaurés',
          'boutonText': 'CONFIRMER',
          'actionKey': 'motifAnnulation',
          'actionLabel': 'annule',
          'minLength': 8,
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
        _errorMessage = 'Motif requis';
        _isValid = false;
      } else if (text.length < minLength) {
        _errorMessage = 'Au moins $minLength caractères';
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

    final String actionKey = _config['actionKey'].toString();
    final String actionLabel = _config['actionLabel'].toString();
    
    final Map<String, dynamic> result = <String, dynamic>{
      'confirmed': true,
      'typeAnnulation': widget.typeAnnulation,
    };
    
    result[actionKey] = _motifController.text.trim();
    result['${actionLabel}Par'] = widget.nomUtilisateur;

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

    return ScaleTransition(
      scale: _scaleAnimation,
      child: Dialog(
        backgroundColor: Colors.transparent,
        elevation: 0,
        insetPadding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          constraints: BoxConstraints(
            maxWidth: 400,
            maxHeight: screenHeight * 0.75,
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                blurRadius: 10,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // En-tête avec icône et titre
              _buildMobileHeader(),
              
              // Contenu principal
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: _buildMobileContent(),
                ),
              ),
              
              // Boutons d'action
              _buildMobileActions(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMobileHeader() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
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
          topLeft: Radius.circular(16),
          topRight: Radius.circular(16),
        ),
      ),
      child: Column(
        children: [
          // Icône animée
          AnimatedBuilder(
            animation: _pulseAnimation,
            builder: (context, child) {
              return Transform.scale(
                scale: _pulseAnimation.value,
                child: Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.2),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.white.withOpacity(0.3),
                        blurRadius: 8,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    _config['icone'],
                    size: 24,
                    color: Colors.white,
                  ),
                ),
              );
            },
          ),
          
          const SizedBox(height: 10),
          
          // Titre
          Text(
            _config['titre'],
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          
          const SizedBox(height: 4),
          
          // Sous-titre
          Text(
            _config['sousTitre'],
            style: const TextStyle(
              fontSize: 12,
              color: Colors.white70,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildMobileContent() {
    final dateTransfert = widget.transfert['dateTransfert'] as Timestamp?;
    final List<dynamic> produits = widget.transfert['produits'] ?? [];

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Informations du transfert (version compacte)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  _config['couleurPrimaire'].withOpacity(0.08),
                  _config['couleurPrimaire'].withOpacity(0.05),
                ],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _config['couleurPrimaire'].withOpacity(0.3),
                width: 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ID et date
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: _config['couleurPrimaire'].withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Icon(
                        Icons.swap_horiz,
                        color: _config['couleurPrimaire'],
                        size: 16,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ID: ${widget.transfert['id'] ?? 'N/A'}',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              color: _config['couleurPrimaire'],
                            ),
                          ),
                          if (dateTransfert != null)
                            Text(
                              DateFormat('dd/MM/yyyy HH:mm').format(dateTransfert.toDate()),
                              style: TextStyle(
                                fontSize: 11,
                                color: Colors.grey.shade600,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 8),
                
                // Magasins (version mobile compacte)
                Text(
                  'De: ${widget.transfert['magasinSourceNom'] ?? 'N/A'}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'Vers: ${widget.transfert['magasinDestinationNom'] ?? 'N/A'}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                
                const SizedBox(height: 6),
                
                // Stats compactes
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.blue.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        '${produits.length} produit${produits.length > 1 ? 's' : ''}',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getBadgeColor().withOpacity(0.2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        _getBadgeText(),
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: _getBadgeColor(),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Champ motif
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _config['motifLabel'],
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: Colors.black87,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(8),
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
                      fontSize: 12,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.all(10),
                    prefixIcon: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Icon(
                        Icons.edit_note,
                        color: Colors.grey.shade600,
                        size: 18,
                      ),
                    ),
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ),
              if (_errorMessage.isNotEmpty) ...[
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.red,
                      size: 12,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _errorMessage,
                      style: const TextStyle(
                        color: Colors.red,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
          
          const SizedBox(height: 12),
          
          // Avertissement compact
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: _config['couleurPrimaire'].withOpacity(0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(
                color: _config['couleurPrimaire'].withOpacity(0.3),
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.info_outline,
                  color: _config['couleurPrimaire'],
                  size: 16,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _config['impactText'],
                    style: TextStyle(
                      fontSize: 11,
                      color: _config['couleurPrimaire'],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMobileActions() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(16),
          bottomRight: Radius.circular(16),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 4,
            offset: const Offset(0, -2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Bouton Annuler
          Expanded(
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade300, width: 1),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: () {
                    final Map<String, dynamic> result = <String, dynamic>{
                      'confirmed': false
                    };
                    
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && Navigator.of(context).canPop()) {
                        Navigator.of(context).pop(result);
                      }
                    });
                  },
                  child: Center(
                    child: Text(
                      'FERMER',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          
          const SizedBox(width: 10),
          
          // Bouton Confirmer
          Expanded(
            flex: 2,
            child: Container(
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: _isValid 
                      ? [_config['couleurPrimaire'], _config['couleurSecondaire']]
                      : [Colors.grey.shade400, Colors.grey.shade500],
                ),
                borderRadius: BorderRadius.circular(8),
                boxShadow: _isValid ? [
                  BoxShadow(
                    color: _config['couleurPrimaire'].withOpacity(0.3),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ] : [],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(8),
                  onTap: _isValid ? _confirmerAction : () {
                    _motifFocusNode.requestFocus();
                    if (_motifController.text.trim().isEmpty) {
                      setState(() {
                        _errorMessage = 'Motif requis';
                      });
                    }
                  },
                  child: Center(
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          _config['icone'],
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          _config['boutonText'],
                          style: const TextStyle(
                            fontSize: 13,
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
        return 'ENTRANT';
      case 'sortant_attente':
        return 'SORTANT';
      case 'realise':
      default:
        return 'RÉALISÉ';
    }
  }
}