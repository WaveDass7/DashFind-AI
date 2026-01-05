import 'package:flutter/material.dart';

class LostTabWidget extends StatefulWidget {
  final VoidCallback? onImageTap;
  final VoidCallback? onPromptTap;

  const LostTabWidget({
    Key? key,
    this.onImageTap,
    this.onPromptTap,
  }) : super(key: key);

  @override
  State<LostTabWidget> createState() => _LostTabWidgetState();
}

class _LostTabWidgetState extends State<LostTabWidget>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  // 🔹 HEADER (lost item specific)
  Widget _buildHeader() {
    final scheme = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 6, 4, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'FIND A LOST ITEM',
            style: TextStyle(
              color: scheme.primary.withOpacity(0.75),
              fontSize: 12,
              fontWeight: FontWeight.w600,
              letterSpacing: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Help us search for your lost item',
            style: TextStyle(
              color: scheme.onSurface,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Add details so we can list it and find matching results.',
            style: TextStyle(
              color: scheme.onSurfaceVariant,
              fontSize: 14,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIButton({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final glow = 0.035 + (_controller.value * 0.02);

        return InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(24),
          splashColor: scheme.primary.withOpacity(0.08),
          highlightColor: Colors.transparent,
          child: SizedBox(
            width: double.infinity,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 18,
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(24),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    scheme.surfaceVariant,
                    scheme.surface,
                  ],
                ),
                border: Border.all(
                  color: scheme.outlineVariant.withOpacity(0.6),
                ),
                boxShadow: [
                  BoxShadow(
                    color: scheme.primary.withOpacity(
                      isDark ? glow : glow * 0.6,
                    ),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: scheme.primary.withOpacity(0.12),
                    ),
                    child: Icon(
                      icon,
                      size: 34,
                      color: scheme.primary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurface,
                      fontSize: 17,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: scheme.onSurfaceVariant,
                      fontSize: 13.5,
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(28),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withOpacity(
              Theme.of(context).brightness == Brightness.dark ? 0.25 : 0.08,
            ),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildHeader(),

          Expanded(
            child: _buildAIButton(
              title: 'Add item photo',
              subtitle: 'Upload a photo of the lost item',
              icon: Icons.center_focus_strong,
              onTap: widget.onImageTap,
            ),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: _buildAIButton(
              title: 'Describe the item',
              subtitle: 'Tell us what you lost in your own words',
              icon: Icons.auto_awesome,
              onTap: widget.onPromptTap,
            ),
          ),
        ],
      ),
    );
  }
}
