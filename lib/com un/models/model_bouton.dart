import 'dart:math';

import 'package:flutter/material.dart';

/// Un bouton d'action avancé avec gestion des états de chargement professionnels
/// et animations modernes qui empêche les doubles soumissions.
///
/// Offre une expérience utilisateur améliorée avec des animations fluides,
/// un design moderne et une grande personnalisation.
class SafeActionButton extends StatefulWidget {
  /// Le texte à afficher sur le bouton
  final String text;

  /// L'action à exécuter lorsque le bouton est pressé
  final Future<void> Function() onPressed;

  /// Couleur principale du bouton
  final Color color;

  /// Couleur du texte du bouton
  final Color textColor;

  /// Couleur du bouton en état désactivé
  final Color disabledColor;

  /// Couleur du texte en état désactivé
  final Color disabledTextColor;

  /// Texte alternatif à afficher pendant le traitement
  final String processingText;

  /// Icône à afficher à côté du texte du bouton
  final IconData? icon;

  /// Taille du texte du bouton
  final double fontSize;

  /// Rayon des coins arrondis du bouton
  final double borderRadius;

  /// Largeur du bouton (null = automatique)
  final double? width;

  /// Hauteur du bouton
  final double height;

  /// Durée minimale de désactivation du bouton
  final Duration minDisableDuration;

  /// Type d'animation pendant le chargement
  final LoadingAnimationType loadingAnimationType;

  /// Couleur de l'indicateur de chargement
  final Color loadingColor;

  /// Callback appelé en cas d'erreur
  final void Function(Object error)? onError;

  /// Callback appelé lorsque l'action est complétée avec succès
  final void Function()? onSuccess;

  /// Indique si le bouton est initialement désactivé
  final bool initiallyDisabled;

  /// Padding interne du bouton
  final EdgeInsetsGeometry padding;

  /// Élévation du bouton (ombre)
  final double elevation;

  /// Espacement entre l'icône et le texte
  final double iconSpacing;

  /// Épaisseur de la bordure pour certains styles
  final double borderWidth;

  const SafeActionButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.color = const Color(0xFF4CAF50),
    this.textColor = Colors.white,
    this.disabledColor = const Color(0xFFE0E0E0),
    this.disabledTextColor = const Color(0xFF9E9E9E),
    this.processingText = "Traitement en cours...",
    this.icon,
    this.fontSize = 14,
    this.borderRadius = 8,
    this.width,
    this.height = 50,
    this.minDisableDuration = const Duration(milliseconds: 500),
    this.loadingAnimationType = LoadingAnimationType.circular,
    this.loadingColor = Colors.white,
    this.onError,
    this.onSuccess,
    this.initiallyDisabled = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    this.elevation = 3,
    this.iconSpacing = 8,
    this.borderWidth = 2,
  }) : super(key: key);

  @override
  State<SafeActionButton> createState() => _SafeActionButtonState();
}

/// Type d'animation de chargement pour le bouton
enum LoadingAnimationType {
  /// Animation circulaire classique
  circular,
  
  /// Animation linéaire en barre horizontale
  linearProgress,
  
  /// Animation de pulsation du bouton entier
  pulse,
  
  /// Animation de balayage lumineux
  shimmer,

  /// Animation minimaliste avec points
  dots,
}

class _SafeActionButtonState extends State<SafeActionButton> with SingleTickerProviderStateMixin {
  bool _isProcessing = false;
  bool _isDisabled = false;
  
  // Contrôleur pour les animations
  late AnimationController _animationController;
  late Animation<double> _pulseAnimation;
  late Animation<double> _shimmerAnimation;

  @override
  void initState() {
    super.initState();
    _isDisabled = widget.initiallyDisabled;
    
    // Configuration des animations
    _animationController = AnimationController(
      vsync: this, 
      duration: const Duration(milliseconds: 1500),
    )..repeat(reverse: widget.loadingAnimationType == LoadingAnimationType.pulse);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut)
    );
    
    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut)
    );
    
    if (widget.loadingAnimationType == LoadingAnimationType.shimmer) {
      _animationController.repeat();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _handlePressed() async {
    // Si déjà en cours de traitement ou désactivé, ne rien faire
    if (_isProcessing || _isDisabled) {
      return;
    }

    // Marquer comme en cours de traitement et déclencher un rebuild
    setState(() {
      _isProcessing = true;
    });
    
    // Démarrer l'animation selon le type
    if (widget.loadingAnimationType == LoadingAnimationType.pulse) {
      _animationController.repeat(reverse: true);
    } else if (widget.loadingAnimationType == LoadingAnimationType.shimmer) {
      _animationController.repeat();
    }

    // Enregistrer le temps de début pour assurer une durée minimale
    final startTime = DateTime.now();

    try {
      // Exécuter l'action fournie
      await widget.onPressed();

      // Appeler le callback de succès si fourni
      if (widget.onSuccess != null && mounted) {
        widget.onSuccess!();
      }
    } catch (error) {
      // Gérer l'erreur
      print('Erreur dans SafeActionButton: $error');

      // Appeler le callback d'erreur si fourni
      if (widget.onError != null && mounted) {
        widget.onError!(error);
      }
    } finally {
      // Calculer le temps écoulé
      final elapsedTime = DateTime.now().difference(startTime);

      // Si le temps écoulé est inférieur à la durée minimale, attendre
      if (elapsedTime < widget.minDisableDuration) {
        await Future.delayed(widget.minDisableDuration - elapsedTime);
      }

      // Remettre à l'état normal si le widget est toujours monté
      if (mounted) {
        setState(() {
          _isProcessing = false;
        });
        
        // Arrêter les animations si nécessaire
        if (widget.loadingAnimationType == LoadingAnimationType.pulse) {
          _animationController.reset();
        }
      }
    }
  }

  // Méthode publique pour activer/désactiver le bouton de l'extérieur
  void setEnabled(bool enabled) {
    if (mounted) {
      setState(() {
        _isDisabled = !enabled;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isDisabled = _isProcessing || _isDisabled;
    
    // Construire le widget de base selon l'animation
    Widget buttonWidget = Container(
      width: widget.width,
      height: widget.height,
      child: ElevatedButton(
        onPressed: isDisabled ? null : _handlePressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: isDisabled ? widget.disabledColor : widget.color,
          foregroundColor: isDisabled ? widget.disabledTextColor : widget.textColor,
          elevation: isDisabled ? 0 : widget.elevation,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(widget.borderRadius),
            side: widget.loadingAnimationType == LoadingAnimationType.pulse 
                ? BorderSide(color: widget.color.withOpacity(0.5), width: widget.borderWidth)
                : BorderSide.none,
          ),
          padding: widget.padding,
        ),
        child: _buildButtonContent(),
      ),
    );
    
    // Appliquer les transformations d'animation le cas échéant
    if (_isProcessing) {
      switch (widget.loadingAnimationType) {
        case LoadingAnimationType.pulse:
          buttonWidget = ScaleTransition(
            scale: _pulseAnimation,
            child: buttonWidget,
          );
          break;
          
        case LoadingAnimationType.shimmer:
          buttonWidget = ShaderMask(
            shaderCallback: (bounds) {
              return LinearGradient(
                colors: [
                  widget.disabledColor,
                  widget.loadingColor.withOpacity(0.5),
                  widget.disabledColor,
                ],
                stops: [0.0, 0.5, 1.0],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                transform: GradientRotation(_shimmerAnimation.value * 3.14),
              ).createShader(bounds);
            },
            blendMode: BlendMode.srcATop,
            child: buttonWidget,
          );
          break;
          
        default:
          // Pas de transformation pour les autres types d'animation
          break;
      }
    }
    
    return buttonWidget;
  }

  Widget _buildButtonContent() {
    if (_isProcessing) {
      // Différents types d'indicateurs de chargement selon le type
      switch (widget.loadingAnimationType) {
        case LoadingAnimationType.circular:
          return Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  valueColor: AlwaysStoppedAnimation<Color>(widget.loadingColor),
                ),
              ),
              SizedBox(width: widget.iconSpacing),
              Text(
                widget.processingText,
                style: TextStyle(
                  fontSize: widget.fontSize,
                  color: widget.disabledTextColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          );
          
        case LoadingAnimationType.linearProgress:
          return Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.processingText,
                style: TextStyle(
                  fontSize: widget.fontSize,
                  color: widget.disabledTextColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              ClipRRect(
                borderRadius: BorderRadius.circular(2),
                child: SizedBox(
                  width: double.infinity,
                  height: 2,
                  child: LinearProgressIndicator(
                    valueColor: AlwaysStoppedAnimation<Color>(widget.loadingColor),
                    backgroundColor: widget.disabledColor.withOpacity(0.3),
                  ),
                ),
              ),
            ],
          );
          
        case LoadingAnimationType.dots:
          return _buildLoadingDots();
          
        default:
          // Pour les animations Pulse et Shimmer, afficher seulement le texte
          return Text(
            widget.processingText,
            style: TextStyle(
              fontSize: widget.fontSize,
              fontWeight: FontWeight.bold,
              color: widget.disabledTextColor,
            ),
          );
      }
    } else {
      if (widget.icon != null) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(widget.icon, size: widget.fontSize + 4),
            SizedBox(width: widget.iconSpacing),
            Text(
              widget.text,
              style: TextStyle(
                fontSize: widget.fontSize,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        );
      } else {
        return Text(
          widget.text,
          style: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.bold,
          ),
        );
      }
    }
  }
  
  // Animation spéciale avec points pour un look minimaliste
  Widget _buildLoadingDots() {
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          widget.processingText,
          style: TextStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.bold,
            color: widget.disabledTextColor,
          ),
        ),
        SizedBox(width: widget.iconSpacing),
        _DotLoadingIndicator(
          color: widget.loadingColor,
          size: widget.fontSize * 0.8,
        ),
      ],
    );
  }
}

/// Indicateur de chargement avec points animés pour un look minimaliste
class _DotLoadingIndicator extends StatefulWidget {
  final Color color;
  final double size;
  
  const _DotLoadingIndicator({
    required this.color,
    required this.size,
  });
  
  @override
  _DotLoadingIndicatorState createState() => _DotLoadingIndicatorState();
}

class _DotLoadingIndicatorState extends State<_DotLoadingIndicator> with TickerProviderStateMixin {
  late AnimationController _controller;
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..repeat();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(3, (index) {
            final delay = index * 0.2;
            final opacity = sin((_controller.value * 2 * 3.14 + delay) % (2 * 3.14));
            
            return Padding(
              padding: EdgeInsets.symmetric(horizontal: 1.5),
              child: Opacity(
                opacity: 0.3 + 0.7 * opacity.clamp(0.0, 1.0),
                child: Container(
                  width: widget.size,
                  height: widget.size,
                  decoration: BoxDecoration(
                    color: widget.color,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

/// Extension du SafeActionButton qui offre des variantes prédéfinies
/// pour différentes actions courantes (confirmation, suppression, etc.)
class SafeActionButtons {
  /// Bouton de soumission principal (vert)
  static SafeActionButton primary({
    required String text,
    required Future<void> Function() onPressed,
    IconData? icon,
    double? width,
    double height = 50,
    LoadingAnimationType loadingAnimationType = LoadingAnimationType.circular,
    void Function(Object error)? onError,
    void Function()? onSuccess,
    bool initiallyDisabled = false,
  }) {
    return SafeActionButton(
      text: text,
      onPressed: onPressed,
      color: const Color(0xFF4CAF50), // Vert
      icon: icon,
      width: width,
      height: height,
      loadingAnimationType: loadingAnimationType,
      onError: onError,
      onSuccess: onSuccess,
      initiallyDisabled: initiallyDisabled,
    );
  }

  /// Bouton de suppression (rouge)
  static SafeActionButton danger({
    required String text,
    required Future<void> Function() onPressed,
    IconData? icon = Icons.delete_outline,
    double? width,
    double height = 50,
    LoadingAnimationType loadingAnimationType = LoadingAnimationType.linearProgress,
    void Function(Object error)? onError,
    void Function()? onSuccess,
    bool initiallyDisabled = false,
  }) {
    return SafeActionButton(
      text: text,
      onPressed: onPressed,
      color: const Color(0xFFF44336), // Rouge
      icon: icon,
      width: width,
      height: height,
      loadingAnimationType: loadingAnimationType,
      onError: onError,
      onSuccess: onSuccess,
      initiallyDisabled: initiallyDisabled,
      processingText: "Suppression en cours...",
    );
  }

  /// Bouton d'action secondaire (bleu)
  static SafeActionButton secondary({
    required String text,
    required Future<void> Function() onPressed,
    IconData? icon,
    double? width,
    double height = 50,
    LoadingAnimationType loadingAnimationType = LoadingAnimationType.dots,
    void Function(Object error)? onError,
    void Function()? onSuccess,
    bool initiallyDisabled = false,
  }) {
    return SafeActionButton(
      text: text,
      onPressed: onPressed,
      color: const Color(0xFF2196F3), // Bleu
      icon: icon,
      width: width,
      height: height,
      loadingAnimationType: loadingAnimationType,
      onError: onError,
      onSuccess: onSuccess,
      initiallyDisabled: initiallyDisabled,
    );
  }

  /// Bouton d'enregistrement (orange)
  static SafeActionButton save({
    String text = "Enregistrer",
    required Future<void> Function() onPressed,
    IconData icon = Icons.save,
    double? width,
    double height = 50,
    LoadingAnimationType loadingAnimationType = LoadingAnimationType.shimmer,
    void Function(Object error)? onError,
    void Function()? onSuccess,
    bool initiallyDisabled = false,
  }) {
    return SafeActionButton(
      text: text,
      onPressed: onPressed,
      color: const Color(0xFFFF9800), // Orange
      icon: icon,
      width: width,
      height: height,
      loadingAnimationType: loadingAnimationType,
      onError: onError,
      onSuccess: onSuccess,
      initiallyDisabled: initiallyDisabled,
      processingText: "Enregistrement en cours...",
    );
  }

  /// Bouton personnalisé avec la couleur spécifiée
  static SafeActionButton custom({
    required String text,
    required Future<void> Function() onPressed,
    required Color color,
    Color textColor = Colors.white,
    IconData? icon,
    double? width,
    double height = 50,
    String processingText = "Traitement en cours...",
    LoadingAnimationType loadingAnimationType = LoadingAnimationType.pulse,
    void Function(Object error)? onError,
    void Function()? onSuccess,
    bool initiallyDisabled = false,
    double borderRadius = 8,
  }) {
    return SafeActionButton(
      text: text,
      onPressed: onPressed,
      color: color,
      textColor: textColor,
      icon: icon,
      width: width,
      height: height,
      processingText: processingText,
      loadingAnimationType: loadingAnimationType,
      onError: onError,
      onSuccess: onSuccess,
      initiallyDisabled: initiallyDisabled,
      borderRadius: borderRadius,
    );
  }
}