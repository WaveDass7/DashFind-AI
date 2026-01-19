import 'package:flutter/material.dart';

Widget buildDraggableInfoSheet() {
  return DraggableScrollableSheet(
    initialChildSize: 0.5,
    minChildSize: 0.12,
    maxChildSize: 0.85,
    builder: (context, scrollController) {
      final theme = Theme.of(context);
      final colorScheme = theme.colorScheme;

      return Container(
        decoration: BoxDecoration(
          color: colorScheme.surface.withOpacity(0.95),
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.12),
              blurRadius: 25,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 10),

            // Drag handle
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withOpacity(0.25),
                borderRadius: BorderRadius.circular(12),
              ),
            ),

            const SizedBox(height: 14),

            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  AnimatedInfoTile(
                    icon: Icons.search_rounded,
                    title: "Lost Item",
                    description:
                    "Easily report your lost item and let our AI begin searching immediately.",
                    delay: 100,
                  ),
                  AnimatedInfoTile(
                    icon: Icons.check_circle_outline,
                    title: "Found Item",
                    description:
                    "Upload any item you’ve found and help it get back to the rightful owner.",
                    delay: 200,
                  ),
                  AnimatedInfoTile(
                    icon: Icons.auto_mode_rounded,
                    title: "AI Matching",
                    description:
                    "AI finds items that closely match your report instantly.",
                    delay: 300,
                  ),
                  AnimatedInfoTile(
                    icon: Icons.location_on_outlined,
                    title: "Nearby Search",
                    description:
                    "Browse items found around your current location with real-time updates.",
                    delay: 400,
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class AnimatedInfoTile extends StatefulWidget {
  final IconData icon;
  final String title;
  final String description;
  final int delay;

  const AnimatedInfoTile({
    super.key,
    required this.icon,
    required this.title,
    required this.description,
    required this.delay,
  });

  @override
  State<AnimatedInfoTile> createState() => _AnimatedInfoTileState();
}

class _AnimatedInfoTileState extends State<AnimatedInfoTile>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> fadeAnimation;
  late Animation<Offset> slideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 450),
    );

    fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOut,
      ),
    );

    slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.18),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic),
    );

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return FadeTransition(
      opacity: fadeAnimation,
      child: SlideTransition(
        position: slideAnimation,
        child: Container(
          margin: const EdgeInsets.only(bottom: 18),
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            color: colorScheme.surfaceVariant.withOpacity(0.4),
            border: Border.all(
              color: colorScheme.outline.withOpacity(0.08),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.05),
                blurRadius: 12,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ICON
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: colorScheme.primary.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Icon(
                  widget.icon,
                  size: 28,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(width: 16),

              // TEXT
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.description,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        height: 1.45,
                        color: colorScheme.onSurface.withOpacity(0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
