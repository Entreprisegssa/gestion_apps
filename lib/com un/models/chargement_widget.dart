import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';

class WidgetChargementYedie extends StatefulWidget {
  final String? message;
  final Color? couleurPrimaire;
  final Color? couleurSecondaire;  
  final Color? couleurTexte;
  final double taille;
  final double epaisseur;
  final TextStyle? styleTexte;
  final Widget? iconePersonnalisee;
  final bool avecAnimation;
  final Duration dureeAnimation;
  final bool centreEcran;
  final EdgeInsetsGeometry? padding;
  final Color? couleurFond;
  final double? rayonBordure;
  final BoxShadow? ombre;
  final bool avecPulsation;
  final List<Color>? couleursDegrades;

  const WidgetChargementYedie({
    Key? key,
    this.message,
    this.couleurPrimaire,
    this.couleurSecondaire,
    this.couleurTexte,
    this.taille = 40.0,
    this.epaisseur = 4.0,
    this.styleTexte,
    this.iconePersonnalisee,
    this.avecAnimation = true,
    this.dureeAnimation = const Duration(milliseconds: 1500),
    this.centreEcran = true,
    this.padding,
    this.couleurFond,
    this.rayonBordure,
    this.ombre,
    this.avecPulsation = false,
    this.couleursDegrades,
  }) : super(key: key);

  // Constructeurs nommés pour différents styles
  const WidgetChargementYedie.simple({
    Key? key,
    String? message,
    Color? couleur,
    double taille = 30.0,
  }) : this(
          key: key,
          message: message,
          couleurPrimaire: couleur,
          taille: taille,
          centreEcran: false,
        );

  const WidgetChargementYedie.elegante({
    Key? key,
    String? message,
    Color? couleurPrimaire,
    Color? couleurFond,
  }) : this(
          key: key,
          message: message,
          couleurPrimaire: couleurPrimaire,
          couleurFond: couleurFond,
          taille: 50.0,
          epaisseur: 5.0,
          avecPulsation: true,
          rayonBordure: 16.0,
          padding: const EdgeInsets.all(24.0),
        );

  const WidgetChargementYedie.pleinEcran({
    Key? key,
    required String message,
    Color? couleurFond,
    List<Color>? couleursDegrades,
  }) : this(
          key: key,
          message: message,
          couleurFond: couleurFond,
          couleursDegrades: couleursDegrades,
          taille: 60.0,
          epaisseur: 6.0,
          avecPulsation: true,
          rayonBordure: 20.0,
          padding: const EdgeInsets.all(32.0),
        );

  @override
  State<WidgetChargementYedie> createState() => _WidgetChargementYedieState();
}

class _WidgetChargementYedieState extends State<WidgetChargementYedie>
    with TickerProviderStateMixin {
  late AnimationController _rotationController;
  late AnimationController _pulsationController;
  late Animation<double> _rotationAnimation;
  late Animation<double> _pulsationAnimation;

  @override
  void initState() {
    super.initState();
    
    // Animation de rotation
    _rotationController = AnimationController(
      duration: widget.dureeAnimation,
      vsync: this,
    );
    _rotationAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(
      parent: _rotationController,
      curve: Curves.linear,
    ));

    // Animation de pulsation
    _pulsationController = AnimationController(
      duration: const Duration(milliseconds: 1000),
      vsync: this,
    );
    _pulsationAnimation = Tween<double>(
      begin: 0.8,
      end: 1.2,
    ).animate(CurvedAnimation(
      parent: _pulsationController,
      curve: Curves.easeInOut,
    ));

    if (widget.avecAnimation) {
      _rotationController.repeat();
    }
    
    if (widget.avecPulsation) {
      _pulsationController.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _rotationController.dispose();
    _pulsationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final couleurPrimaire = widget.couleurPrimaire ?? AppColors.vert;
    final couleurSecondaire = widget.couleurSecondaire ?? couleurPrimaire.withOpacity(0.3);
    final couleurTexte = widget.couleurTexte ?? AppColors.gris;

    Widget contenuChargement = Column(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        // Indicateur de chargement
        AnimatedBuilder(
          animation: widget.avecPulsation ? 
            Listenable.merge([_rotationAnimation, _pulsationAnimation]) : 
            _rotationAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: widget.avecPulsation ? _pulsationAnimation.value : 1.0,
              child: Transform.rotate(
                angle: widget.avecAnimation ? _rotationAnimation.value * 2 * 3.14159 : 0,
                child: widget.iconePersonnalisee ?? _buildIndicateurCirculaire(
                  couleurPrimaire, 
                  couleurSecondaire
                ),
              ),
            );
          },
        ),
        
        // Message de chargement
        if (widget.message != null) ...[
          const SizedBox(height: 16),
          Text(
            widget.message!,
            style: widget.styleTexte ?? TextStyle(
              color: couleurTexte,
              fontSize: 16,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ],
    );

    // Conteneur avec style optionnel
    if (widget.couleurFond != null || widget.rayonBordure != null || 
        widget.ombre != null || widget.couleursDegrades != null) {
      contenuChargement = Container(
        padding: widget.padding ?? const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: widget.couleursDegrades == null ? widget.couleurFond : null,
          gradient: widget.couleursDegrades != null ? 
            LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: widget.couleursDegrades!,
            ) : null,
          borderRadius: widget.rayonBordure != null ? 
            BorderRadius.circular(widget.rayonBordure!) : null,
          boxShadow: widget.ombre != null ? [widget.ombre!] : [
            if (widget.couleurFond != null)
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                spreadRadius: 2,
                offset: const Offset(0, 4),
              ),
          ],
        ),
        child: contenuChargement,
      );
    }

    // Centrage si nécessaire
    if (widget.centreEcran) {
      return Center(child: contenuChargement);
    }

    return contenuChargement;
  }

  Widget _buildIndicateurCirculaire(Color couleurPrimaire, Color couleurSecondaire) {
    return Container(
      width: widget.taille,
      height: widget.taille,
      child: CircularProgressIndicator(
        strokeWidth: widget.epaisseur,
        valueColor: AlwaysStoppedAnimation<Color>(couleurPrimaire),
        backgroundColor: couleurSecondaire,
      ),
    );
  }
}

// Widget spécialisé pour les overlays de chargement
class OverlayChargementYedie extends StatelessWidget {
  final Widget child;
  final bool estEnChargement;
  final String? messageChargement;
  final Color? couleurOverlay;
  final Color? couleurChargement;

  const OverlayChargementYedie({
    Key? key,
    required this.child,
    required this.estEnChargement,
    this.messageChargement,
    this.couleurOverlay,
    this.couleurChargement,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (estEnChargement)
          Container(
            color: couleurOverlay ?? Colors.black.withOpacity(0.5),
            child: WidgetChargementYedie.elegante(
              message: messageChargement ?? 'Chargement en cours...',
              couleurPrimaire: couleurChargement ?? AppColors.vert,
              couleurFond: Colors.white,
            ),
          ),
      ],
    );
  }
}

// Widget pour les boutons avec état de chargement
class BoutonAvecChargement extends StatelessWidget {
  final String texte;
  final VoidCallback? onPressed;
  final bool estEnChargement;
  final Color? couleur;
  final Color? couleurTexte;
  final EdgeInsetsGeometry? padding;
  final double? largeur;
  final double? hauteur;

  const BoutonAvecChargement({
    Key? key,
    required this.texte,
    this.onPressed,
    this.estEnChargement = false,
    this.couleur,
    this.couleurTexte,
    this.padding,
    this.largeur,
    this.hauteur,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: largeur,
      height: hauteur ?? 48,
      child: ElevatedButton(
        onPressed: estEnChargement ? null : onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: couleur ?? AppColors.vert,
          foregroundColor: couleurTexte ?? Colors.white,
          padding: padding ?? const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        child: estEnChargement
            ? const WidgetChargementYedie.simple(
                taille: 20,
                couleur: Colors.white,
              )
            : Text(
                texte,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
      ),
    );
  }
}