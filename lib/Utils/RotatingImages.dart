import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class StackedItemImageSwitcher extends StatefulWidget {
  final String? lostItemId;
  final String? foundItemId;

  /// AI confidence: 0.0 → 1.0
  final double confidence;

  const StackedItemImageSwitcher({
    super.key,
    this.lostItemId,
    this.foundItemId,
    this.confidence = 0.0,
  });

  @override
  State<StackedItemImageSwitcher> createState() =>
      _StackedItemImageSwitcherState();
}

class _StackedItemImageSwitcherState
    extends State<StackedItemImageSwitcher>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  String? lostImage;
  String? foundImage;

  bool showFoundOnTop = true;
  Timer? _timer;
  bool _paused = false;

  late final AnimationController _glowController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _glowController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _loadImages();
    _startAutoSwitch();
  }

  void _startAutoSwitch() {
    _timer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!_paused && lostImage != null && foundImage != null) {
        setState(() => showFoundOnTop = !showFoundOnTop);
      }
    });
  }

  Future<void> _loadImages() async {
    Future<String?> load(String? id) async {
      if (id == null) return null;
      final doc = await FirebaseFirestore.instance
          .collection('all_items')
          .doc(id)
          .get();

      final data = doc.data();
      if (data != null &&
          data['images'] is List &&
          data['images'].isNotEmpty) {
        return data['images'][0];
      }
      return null;
    }

    final lost = await load(widget.lostItemId);
    final found = await load(widget.foundItemId);

    if (mounted) {
      setState(() {
        lostImage = lost;
        foundImage = found;
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    _glowController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _paused = state != AppLifecycleState.resumed;
    if (_paused) {
      _glowController.stop();
    } else {
      _glowController.repeat(reverse: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final topImage = showFoundOnTop ? foundImage : lostImage;
    final backImage = showFoundOnTop ? lostImage : foundImage;

    // Confidence-driven glow strength
    final double glowStrength =
    widget.confidence.clamp(0.0, 1.0);

    return GestureDetector(
      onTap: () {
        setState(() => showFoundOnTop = !showFoundOnTop);
      },
      onLongPressStart: (_) => _paused = true,
      onLongPressEnd: (_) => _paused = false,
      child: SizedBox(
        width: 56,
        height: 56,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            // 🔹 BACK IMAGE
            Positioned(
              left: 4,
              top: 4,
              child: _CircleImage(
                imageUrl: backImage,
                scheme: scheme,
                elevation: 2,
              ),
            ),

            // 🔹 FRONT IMAGE + CONFIDENCE GLOW
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 450),
              transitionBuilder: (child, animation) {
                return FadeTransition(
                  opacity: animation,
                  child: ScaleTransition(
                    scale: Tween(begin: 0.95, end: 1.0)
                        .animate(animation),
                    child: child,
                  ),
                );
              },
              child: AnimatedBuilder(
                key: ValueKey(showFoundOnTop),
                animation: _glowController,
                builder: (_, __) {
                  final pulse =
                      0.6 + (_glowController.value * 0.4);

                  return Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        if (glowStrength > 0)
                          BoxShadow(
                            color: scheme.secondary
                                .withOpacity(
                                glowStrength * pulse),
                            blurRadius: 12 + (8 * pulse),
                            spreadRadius:
                            1 + (2 * glowStrength),
                          ),
                      ],
                    ),
                    child: _CircleImage(
                      imageUrl: topImage,
                      scheme: scheme,
                      elevation: 6,
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CircleImage extends StatelessWidget {
  final String? imageUrl;
  final ColorScheme scheme;
  final double elevation;

  const _CircleImage({
    required this.imageUrl,
    required this.scheme,
    this.elevation = 4,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: elevation,
      shape: const CircleBorder(),
      color: scheme.surfaceVariant,
      child: SizedBox(
        width: 48,
        height: 48,
        child: ClipOval(
          child: imageUrl != null
              ? CachedNetworkImage(
            imageUrl: imageUrl!,
            fit: BoxFit.cover,
            placeholder: (_, __) =>
                Container(color: scheme.surfaceVariant),
            errorWidget: (_, __, ___) =>
            const Icon(Icons.broken_image),
          )
              : Icon(
            Icons.inventory_2,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
