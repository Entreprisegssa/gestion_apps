import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter/material.dart';
import 'dart:math' as math;

class LimitsService {
  // Singleton pattern
  static final LimitsService _instance = LimitsService._internal();

  factory LimitsService() {
    return _instance;
  }

  LimitsService._internal();

  // Constantes pour les noms de collection et document dans Firestore
  final String _collectionPath = 'PERMISSIONS';
  final String _documentId = 'limites';

  // Clés pour les champs dans Firestore
  final String _magasinsKey = 'nombre_magasin';
  final String _utilisateursKey = 'nombre_utilisateurs';
  final String _produitsKey = 'nombre_produits';

  // Référence à Firestore
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Cache pour les limites
  Map<String, int> _limitsCache = {};
  bool _isInitialized = false;

  // Initialiser le service et charger les limites depuis Firestore
  Future<void> initialize() async {
    if (_isInitialized) return;

    try {
      DocumentSnapshot doc =
          await _firestore.collection(_collectionPath).doc(_documentId).get();

      if (doc.exists) {
        Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
        _limitsCache = {
          _magasinsKey: data[_magasinsKey] ?? 2,
          _utilisateursKey: data[_utilisateursKey] ?? 5,
          _produitsKey: data[_produitsKey] ?? 10,
        };
      } else {
        _limitsCache = {
          _magasinsKey: 2,
          _utilisateursKey: 5,
          _produitsKey: 10,
        };
      }

      _isInitialized = true;
    } catch (e) {
      print('Erreur lors de l\'initialisation du service de limites: $e');
      throw Exception(
          'Impossible de charger les limites. Veuillez réessayer plus tard.');
    }
  }

  // Vérifier si la création d'un nouveau magasin est autorisée
  Future<bool> canCreateStore(BuildContext context) async {
    return await _checkLimit(context, 'magasins', _magasinsKey);
  }

  // Vérifier si la création d'un nouvel utilisateur est autorisée
  Future<bool> canCreateUser(BuildContext context) async {
    return await _checkLimit(context, 'appsusers', _utilisateursKey);
  }

  // Vérifier si la création d'un nouveau produit est autorisée
  Future<bool> canCreateProduct(BuildContext context) async {
    return await _checkLimit(context, 'produits', _produitsKey);
  }

  // Fonction générique pour vérifier une limite
  Future<bool> _checkLimit(
      BuildContext context, String entityName, String limitKey) async {
    await initialize();

    // Récupérer la limite actuelle
    int limit = _limitsCache[limitKey] ?? 0;

    // Compter le nombre d'entités existantes
    int count = await _countEntities(entityName);

    // Vérifier si la limite est atteinte
    if (count >= limit) {
      // Afficher une alerte
      _showLimitReachedDialog(context, entityName, limit);
      return false;
    }

    return true;
  }

  // Compter le nombre d'entités existantes
  Future<int> _countEntities(String entityType) async {
    try {
      QuerySnapshot snapshot;

      switch (entityType) {
        case 'magasins':
          snapshot = await _firestore.collection('magasins').get();
          break;
        case 'appsusers':
          snapshot = await _firestore.collection('appsusers').get();
          break;
        case 'produits':
          snapshot = await _firestore.collection('produits').get();
          break;
        default:
          return 0;
      }

      return snapshot.size;
    } catch (e) {
      print('Erreur lors du comptage des $entityType: $e');
      return 0;
    }
  }

  void _showLimitReachedDialog(
      BuildContext context, String entityType, int limit) {
    // Choisir une icône et une couleur en fonction du type d'entité
    IconData icon;
    Color color;

    switch (entityType) {
      case 'magasins':
        icon = Icons.store;
        color = Colors.blue[700]!;
        break;
      case 'appsusers':
        icon = Icons.people;
        color = Colors.orange[700]!;
        break;
      case 'produits':
        icon = Icons.inventory;
        color = Colors.green[700]!;
        break;
      default:
        icon = Icons.warning;
        color = Colors.red;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return AnimatedLimitDialog(
          entityType: entityType,
          limit: limit,
          icon: icon,
          color: color,
        );
      },
    );
  }

  // Obtenir la limite actuelle pour un type donné
  Future<int> getLimit(String entityType) async {
    await initialize();

    switch (entityType) {
      case 'magasins':
        return _limitsCache[_magasinsKey] ?? 0;
      case 'appsusers':
        return _limitsCache[_utilisateursKey] ?? 0;
      case 'produits':
        return _limitsCache[_produitsKey] ?? 0;
      default:
        return 0;
    }
  }

  // Rafraîchir le cache des limites
  Future<void> refreshLimits() async {
    _isInitialized = false;
    await initialize();
  }
}

class AnimatedLimitDialog extends StatefulWidget {
  final String entityType;
  final int limit;
  final IconData icon;
  final Color color;

  const AnimatedLimitDialog({
    Key? key,
    required this.entityType,
    required this.limit,
    required this.icon,
    required this.color,
  }) : super(key: key);

  @override
  _AnimatedLimitDialogState createState() => _AnimatedLimitDialogState();
}

class _AnimatedLimitDialogState extends State<AnimatedLimitDialog>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _iconScaleAnimation;
  late Animation<double> _contentScaleAnimation;
  late Animation<double> _opacityAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: 500),
    );

    _iconScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.0, 0.5, curve: Curves.elasticOut),
      ),
    );

    _contentScaleAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.3, 0.8, curve: Curves.easeOutCubic),
      ),
    );

    _opacityAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(0.3, 0.8, curve: Curves.easeIn),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    String entityName = '';

    switch (widget.entityType) {
      case 'magasins':
        entityName = 'magasins';
        break;
      case 'appsusers':
        entityName = 'utilisateurs';
        break;
      case 'produits':
        entityName = 'produits';
        break;
      default:
        entityName = widget.entityType;
    }

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20.0),
          ),
          elevation: 0,
          backgroundColor: Colors.transparent,
          child: Stack(
            alignment: Alignment.topCenter,
            children: [
              // Contenu principal
              Transform.scale(
                scale: _contentScaleAnimation.value,
                child: Opacity(
                  opacity: _opacityAnimation.value,
                  child: Container(
                    margin: EdgeInsets.only(top: 40),
                    padding: EdgeInsets.only(
                      top: 60,
                      bottom: 20,
                      left: 20,
                      right: 20,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withOpacity(0.3),
                          blurRadius: 20,
                          offset: Offset(0, 10),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Limite Atteinte',
                          style: TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        SizedBox(height: 20),
                        Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 10,
                          ),
                          decoration: BoxDecoration(
                            color: widget.color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${widget.limit}',
                                style: TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: widget.color,
                                ),
                              ),
                              SizedBox(width: 5),
                              Text(
                                entityName,
                                style: TextStyle(
                                  fontSize: 20,
                                  color: Colors.black87,
                                ),
                              ),
                            ],
                          ),
                        ),
                        SizedBox(height: 20),
                        Text(
                          'Vous avez atteint la limite maximale de création.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.black54,
                          ),
                        ),
                        SizedBox(height: 10),
                        Text(
                          'Veuillez contacter l\'administrateur pour augmenter cette limite.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 14,
                            fontStyle: FontStyle.italic,
                            color: Colors.black45,
                          ),
                        ),
                        SizedBox(height: 30),
                        ElevatedButton(
                          onPressed: () {
                            Navigator.of(context).pop();
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: widget.color,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(30),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 30,
                              vertical: 12,
                            ),
                            elevation: 5,
                          ),
                          child: Text(
                            'Compris',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Icône animée en haut
              Transform.scale(
                scale: _iconScaleAnimation.value,
                child: CircleAvatar(
                  radius: 40,
                  backgroundColor: Colors.white,
                  child: CircleAvatar(
                    radius: 35,
                    backgroundColor: widget.color,
                    child: Icon(
                      widget.icon,
                      color: Colors.white,
                      size: 30,
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
