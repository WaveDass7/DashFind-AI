import 'package:flutter/material.dart';

class ProximityRadar extends StatefulWidget {
  final Color color;
  final double size;

  const ProximityRadar({
    super.key,
    required this.color,
    this.size = 160,
  });

  @override
  State<ProximityRadar> createState() => _ProximityRadarState();
}

class _ProximityRadarState extends State<ProximityRadar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 3),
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
      builder: (_, __) {
        return CustomPaint(
          size: Size(widget.size, widget.size),
          painter: _RadarPainter(
            progress: _controller.value,
            color: widget.color,
          ),
        );
      },
    );
  }
}

class _RadarPainter extends CustomPainter {
  final double progress;
  final Color color;

  _RadarPainter({
    required this.progress,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = size.width / 2;

    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Static rings
    for (int i = 1; i <= 3; i++) {
      paint.color = color.withOpacity(0.15);
      canvas.drawCircle(center, maxRadius * (i / 3), paint);
    }

    // Animated pulse
    paint.color = color.withOpacity(1 - progress);
    canvas.drawCircle(center, maxRadius * progress, paint);
  }

  @override
  bool shouldRepaint(covariant _RadarPainter oldDelegate) => true;
}
