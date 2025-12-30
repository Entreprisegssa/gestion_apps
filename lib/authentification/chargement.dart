import 'package:flutter/material.dart';
import 'package:gestion_apps/variable/couleur.dart';
import 'dart:math' as math;

class ChargementLogo extends StatefulWidget {
  final String message;
  final String imagePath;
  final Duration dureeMinimale;
  final Function? onComplete;
  final bool showProgressValue;
  final Stream<double>? progressStream;
  final Color? backgroundColor;
  final List<Color>? gradientColors;
  final AnimationStyle animationStyle;

  const ChargementLogo({
    Key? key,
    required this.imagePath,
    this.message = 'Chargement en cours...',
    this.dureeMinimale = const Duration(seconds: 2),
    this.onComplete,
    this.showProgressValue = false,
    this.progressStream,
    this.backgroundColor,
    this.gradientColors,
    this.animationStyle = AnimationStyle.pulse,
  }) : super(key: key);

  @override
  State<ChargementLogo> createState() => _ChargementLogoState();
}

enum AnimationStyle {
  pulse,
  rotate,
  bounce,
  shimmer,
  wave,
}

class _ChargementLogoState extends State<ChargementLogo> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;
  
  late AnimationController _rotateController;
  late Animation<double> _rotateAnimation;
  
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;
  
  late AnimationController _shimmerController;
  late Animation<double> _shimmerAnimation;
  
  late AnimationController _waveController;
  late Animation<double> _waveAnimation;
  
  double _progress = 0.0;
  bool _isLoading = true;
  String _statusMessage = '';

  @override
  void initState() {
    super.initState();
    
    // Animation de pulsation
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.85, end: 1.15).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    
    // Animation de rotation
    _rotateController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
    _rotateAnimation = Tween<double>(begin: 0.0, end: 2 * math.pi).animate(
      CurvedAnimation(parent: _rotateController, curve: Curves.linear),
    );
    
    // Animation de rebond
    _bounceController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _bounceAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0, end: -20), weight: 1),
      TweenSequenceItem(tween: Tween<double>(begin: -20, end: 0), weight: 1),
    ]).animate(
      CurvedAnimation(parent: _bounceController, curve: Curves.easeInOut),
    );
    
    // Animation de shimmer
    _shimmerController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat();
    _shimmerAnimation = Tween<double>(begin: -1.0, end: 2.0).animate(
      CurvedAnimation(parent: _shimmerController, curve: Curves.linear),
    );
    
    // Animation d'onde
    _waveController = AnimationController(
      duration: const Duration(milliseconds: 2000),
      vsync: this,
    )..repeat();
    _waveAnimation = Tween<double>(begin: 0.0, end: 2 * math.pi).animate(
      CurvedAnimation(parent: _waveController, curve: Curves.linear),
    );

    // Écouteur de progression si disponible
    if (widget.progressStream != null) {
      widget.progressStream!.listen((progress) {
        setState(() {
          _progress = progress;
          _updateStatusMessage();
        });
      });
    }

    // Appeler onComplete après la durée minimale si elle est définie
    if (widget.onComplete != null) {
      Future.delayed(widget.dureeMinimale, () {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
          
          // Attendre la fin des animations
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) {
              widget.onComplete!();
            }
          });
        }
      });
    }
    
    _updateStatusMessage();
  }

  void _updateStatusMessage() {
    if (widget.showProgressValue && widget.progressStream != null) {
      _statusMessage = '${widget.message} (${(_progress * 100).toInt()}%)';
    } else {
      _statusMessage = widget.message;
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _rotateController.dispose();
    _bounceController.dispose();
    _shimmerController.dispose();
    _waveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: widget.backgroundColor ?? Colors.white,
      body: Container(
        decoration: widget.gradientColors != null
            ? BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: widget.gradientColors!,
                ),
              )
            : null,
        child: SafeArea(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Logo avec animation
                _buildAnimatedLogo(),
                const SizedBox(height: 30),
                
                // Indicateur de chargement
                _buildProgressIndicator(),
                
                const SizedBox(height: 20),
                
                // Message de statut avec effet de fade
                AnimatedOpacity(
                  opacity: _isLoading ? 1.0 : 0.0,
                  duration: const Duration(milliseconds: 500),
                  child: Text(
                    _statusMessage,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                      color: AppColors.orange,
                      shadows: [
                        Shadow(
                          blurRadius: 2.0,
                          color: Colors.black.withOpacity(0.2),
                          offset: const Offset(1.0, 1.0),
                        ),
                      ],
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnimatedLogo() {
    switch (widget.animationStyle) {
      case AnimationStyle.pulse:
        return AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Transform.scale(
              scale: _pulseAnimation.value,
              child: Image.asset(
                widget.imagePath,
                width: 120,
                height: 120,
              ),
            );
          },
        );
        
      case AnimationStyle.rotate:
        return AnimatedBuilder(
          animation: _rotateAnimation,
          builder: (context, child) {
            return Transform.rotate(
              angle: _rotateAnimation.value,
              child: Image.asset(
                widget.imagePath,
                width: 120,
                height: 120,
              ),
            );
          },
        );
        
      case AnimationStyle.bounce:
        return AnimatedBuilder(
          animation: _bounceAnimation,
          builder: (context, child) {
            return Transform.translate(
              offset: Offset(0, _bounceAnimation.value),
              child: Image.asset(
                widget.imagePath,
                width: 120,
                height: 120,
              ),
            );
          },
        );
        
      case AnimationStyle.shimmer:
        return AnimatedBuilder(
          animation: _shimmerAnimation,
          builder: (context, child) {
            return ShaderMask(
              shaderCallback: (bounds) {
                return LinearGradient(
                  colors: [
                    Colors.white.withOpacity(0.1),
                    Colors.white.withOpacity(0.9),
                    Colors.white.withOpacity(0.1),
                  ],
                  stops: const [0.0, 0.4, 0.8],
                  begin: Alignment(_shimmerAnimation.value - 1, 0),
                  end: Alignment(_shimmerAnimation.value, 0),
                ).createShader(bounds);
              },
              blendMode: BlendMode.srcATop,
              child: Image.asset(
                widget.imagePath,
                width: 120,
                height: 120,
              ),
            );
          },
        );
        
      case AnimationStyle.wave:
        return AnimatedBuilder(
          animation: _waveAnimation,
          builder: (context, child) {
            return CustomPaint(
              painter: WaveCustomPainter(_waveAnimation.value),
              child: Image.asset(
                widget.imagePath,
                width: 120,
                height: 120,
              ),
            );
          },
        );
        
      default:
        return Image.asset(
          widget.imagePath,
          width: 120,
          height: 120,
        );
    }
  }

  Widget _buildProgressIndicator() {
    if (widget.progressStream != null) {
      return StreamBuilder<double>(
        stream: widget.progressStream,
        builder: (context, snapshot) {
          final progress = snapshot.data ?? 0.0;
          return SizedBox(
            width: 100,
            height: 100,
            child: Stack(
              alignment: Alignment.center,
              children: [
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
                  value: progress,
                  strokeWidth: 5,
                ),
                // Cercle dégradé en arrière-plan
                CircularProgressIndicator(
                  valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange.withOpacity(0.3)),
                  value: 1.0,
                  strokeWidth: 2,
                ),
                if (widget.showProgressValue)
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: TextStyle(
                      color: AppColors.vert,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
              ],
            ),
          );
        },
      );
    } else {
      return SizedBox(
        width: 100,
        height: 100,
        child: Stack(
          alignment: Alignment.center,
          children: [
            // Indicateur de progression infini
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.vert),
              strokeWidth: 5,
            ),
            // Cercle dégradé en arrière-plan
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(AppColors.orange.withOpacity(0.3)),
              value: 1.0,
              strokeWidth: 2,
            ),
          ],
        ),
      );
    }
  }
}

// Peintre personnalisé pour l'effet d'onde
class WaveCustomPainter extends CustomPainter {
  final double animationValue;

  WaveCustomPainter(this.animationValue);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.blue.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;

    for (int i = 0; i < 3; i++) {
      final waveRadius = radius + 10 * (i + 1) * math.sin(animationValue + i * math.pi / 3);
      canvas.drawCircle(center, waveRadius, paint);
    }
  }

  @override
  bool shouldRepaint(WaveCustomPainter oldDelegate) {
    return oldDelegate.animationValue != animationValue;
  }
}