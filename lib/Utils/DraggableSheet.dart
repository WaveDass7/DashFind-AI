import 'package:flutter/material.dart';

Widget buildDraggableInfoSheet() {
  return DraggableScrollableSheet(
    initialChildSize: 0.25,
    minChildSize: 0.15,
    maxChildSize: 0.8,
    builder: (context, scrollController) {
      final theme = Theme.of(context);
      final colorScheme = theme.colorScheme;

      return Container(
        decoration: BoxDecoration(
          color: colorScheme.surface,
          borderRadius: const BorderRadius.vertical(
            top: Radius.circular(28),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 20,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: Column(
          children: [
            const SizedBox(height: 12),

            // Drag handle
            Container(
              width: 42,
              height: 5,
              decoration: BoxDecoration(
                color: colorScheme.onSurface.withOpacity(0.25),
                borderRadius: BorderRadius.circular(12),
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: ListView(
                controller: scrollController,
                padding: const EdgeInsets.all(16),
                children: const [
                  _InfoTile(
                    assetPath: "assets/images/1.png",
                    title: "Lost Item",
                    description:
                    "Report items you have lost and let AI help you find them.",
                  ),
                  _InfoTile(
                    assetPath: "assets/images/2.png",
                    title: "Found Item",
                    description:
                    "Upload items you’ve found to help return them.",
                  ),
                  _InfoTile(
                    assetPath: "assets/images/3.png",
                    title: "AI Matching",
                    description:
                    "Smart AI matches lost and found items instantly.",
                  ),
                  _InfoTile(
                    assetPath: "assets/images/4.png",
                    title: "Nearby Search",
                    description:
                    "Search for items around your location in real-time.",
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

class _InfoTile extends StatelessWidget {
  final String assetPath;
  final String title;
  final String description;

  const _InfoTile({
    required this.assetPath,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: colorScheme.surfaceVariant.withOpacity(0.55),
        border: Border.all(
          color: colorScheme.outline.withOpacity(0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 🔹 BIG IMAGE
          ClipRRect(
            borderRadius: const BorderRadius.vertical(
              top: Radius.circular(20),
            ),
            child: Image.asset(
              assetPath,
              height: 160,
              fit: BoxFit.cover,
            ),
          ),

          // 🔹 TEXT CONTENT
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: theme.textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    height: 1.5,
                    color: colorScheme.onSurface.withOpacity(0.7),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
