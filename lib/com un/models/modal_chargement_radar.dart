import 'dart:math';

import 'package:flutter/material.dart';

class RadarLoadingWidget extends StatefulWidget {
  final Widget child;
  final Color radarColor;
  final double radarWidth;
  final Duration duration;
  final double opacity;

  const RadarLoadingWidget({
    Key? key,
    required this.child,
    this.radarColor = Colors.white,
    this.radarWidth = 4.0,
    this.duration = const Duration(seconds: 30),
    this.opacity = 0.3,
  }) : super(key: key);

  @override
  _RadarLoadingWidgetState createState() => _RadarLoadingWidgetState();
}

class _RadarLoadingWidgetState extends State<RadarLoadingWidget>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: widget.duration,
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Fond semi-transparent
        Container(
          color: Colors.white.withOpacity(widget.opacity),
          // Animation radar
          child: AnimatedBuilder(
            animation: _controller,
            builder: (context, child) {
              return CustomPaint(
                painter: RadarPainter(
                  angle: _controller.value * 2 * pi,
                  color: widget.radarColor,
                  width: widget.radarWidth,
                ),
                size: Size.infinite,
              );
            },
          ),
        ),

        // Contenu final
        widget.child,
      ],
    );
  }
}

class RadarPainter extends CustomPainter {
  final double angle;
  final Color color;
  final double width;

  RadarPainter({
    required this.angle,
    required this.color,
    required this.width,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = max(size.width, size.height) * 0.8;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..shader = SweepGradient(
        colors: [
          color.withOpacity(0.1),
          color.withOpacity(0.8),
          color.withOpacity(0.1),
        ],
        stops: [0.0, 0.5, 1.0],
        startAngle: 0,
        endAngle: angle,
        transform: GradientRotation(angle),
      ).createShader(Rect.fromCircle(center: center, radius: radius));

    canvas.drawCircle(center, radius, paint);
  }

  @override
  bool shouldRepaint(covariant RadarPainter oldDelegate) {
    return angle != oldDelegate.angle ||
        color != oldDelegate.color ||
        width != oldDelegate.width;
  }
}
