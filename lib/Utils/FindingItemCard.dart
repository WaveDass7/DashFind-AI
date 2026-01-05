import 'package:flutter/material.dart';
import 'GradientTransform.dart';

class FindingItemCard extends StatefulWidget {
  final String? imageUrl;
  final String summary;

  const FindingItemCard({
    required this.imageUrl,
    required this.summary,
    super.key,
  });

  @override
  State<FindingItemCard> createState() => _FindingItemCardState();
}

class _FindingItemCardState extends State<FindingItemCard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final shadowStrength = 0.04 + (_controller.value * 0.02);

        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(24),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withOpacity(shadowStrength),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
          ),
          child: Column(
            children: [
              Row(
                children: [
                  _PulsingImage(
                    imageUrl: widget.imageUrl,
                    controller: _controller,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _FindingBadge(controller: _controller),
                        const SizedBox(height: 8),
                        Text(
                          widget.summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              _FlowingSearchBar(controller: _controller),
            ],
          ),
        );
      },
    );
  }
}

class _PulsingImage extends StatelessWidget {
  final String? imageUrl;
  final AnimationController controller;

  const _PulsingImage({
    required this.imageUrl,
    required this.controller,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final scale =
            1.0 + (0.03 * (1 - (controller.value - 0.5).abs() * 2));

        return Transform.scale(
          scale: scale,
          child: Container(
            height: 64,
            width: 64,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              boxShadow: [
                BoxShadow(
                  color: scheme.primary.withOpacity(0.25),
                  blurRadius: 14,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: imageUrl == null
                  ? Container(
                color: scheme.surfaceVariant,
                child: Icon(
                  Icons.image,
                  color: scheme.onSurface.withOpacity(0.4),
                ),
              )
                  : Image.network(
                imageUrl!,
                fit: BoxFit.cover,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FindingBadge extends StatelessWidget {
  final AnimationController controller;

  const _FindingBadge({required this.controller});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final opacity = 0.6 + (controller.value * 0.4);

        return Opacity(
          opacity: opacity,
          child: Container(
            padding:
            const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: scheme.primary.withOpacity(0.12),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              'SEARCHING NEARBY',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.3,
                color: scheme.primary,
              ),
            ),
          ),
        );
      },
    );
  }
}

class _FlowingSearchBar extends StatelessWidget {
  final AnimationController controller;

  const _FlowingSearchBar({required this.controller});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 6,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: AnimatedBuilder(
          animation: controller,
          builder: (context, _) {
            return CustomPaint(
              painter: _FlowPainter(
                progress: controller.value,
                context: context,
              ),
            );
          },
        ),
      ),
    );
  }
}

class _FlowPainter extends CustomPainter {
  final double progress;
  final BuildContext context;

  _FlowPainter({
    required this.progress,
    required this.context,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final scheme = Theme.of(context).colorScheme;

    final backgroundPaint = Paint()
      ..color = scheme.onSurface.withOpacity(0.12)
      ..style = PaintingStyle.fill;

    final flowPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          scheme.primary.withOpacity(0.0),
          scheme.primary,
          scheme.primary.withOpacity(0.0),
        ],
        stops: const [0.25, 0.5, 0.75],
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        transform: SlidingGradientTransform(progress * 2 - 1),
      ).createShader(
        Rect.fromLTWH(0, 0, size.width, size.height),
      );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      backgroundPaint,
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, size.width, size.height),
      flowPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _FlowPainter oldDelegate) => true;
}
