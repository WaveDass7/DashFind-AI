import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:geolocator/geolocator.dart';
import 'package:provider/provider.dart';

import '../../BusinessLogic/nearby_lost_items_provider.dart';

class NearbyLostItems extends StatefulWidget {
  const NearbyLostItems({super.key});

  @override
  State<NearbyLostItems> createState() => _NearbyLostItemsState();
}

class _NearbyLostItemsState extends State<NearbyLostItems> {
  final ScrollController _scrollController = ScrollController();
  bool _loadingLocation = true;

  @override
  void initState() {
    super.initState();
    _initLocation();

    _scrollController.addListener(() {
      final provider = context.read<NearbyLostItemsProvider>();
      if (_scrollController.position.pixels >
          _scrollController.position.maxScrollExtent - 300) {
        provider.fetchNext();
      }
    });
  }

  Future<void> _initLocation() async {
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      permission = await Geolocator.requestPermission();
    }

    final position = await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );

    await context.read<NearbyLostItemsProvider>().setPosition(position);
    setState(() => _loadingLocation = false);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Consumer<NearbyLostItemsProvider>(
        builder: (context, provider, _) {
          return CustomScrollView(
            controller: _scrollController,
            slivers: [
              SliverAppBar(
                title: const Text("Nearby Lost Items"),
                pinned: true,
                backgroundColor: scheme.surface,
                foregroundColor: scheme.onSurface,
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              SliverPersistentHeader(
                pinned: false,
                delegate: _RadiusHeaderDelegate(
                  radiusKm: provider.radiusKm,
                  onChanged: provider.setRadius,
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 12)),

              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                        (context, index) {
                      if (_loadingLocation ||
                          (provider.items.isEmpty && provider.hasMore)) {
                        return const _ShimmerLostItemCard();
                      }

                      if (index == provider.items.length) {
                        if (!provider.hasMore) {
                          return const SizedBox.shrink();
                        }
                        return const _ShimmerLostItemCard();
                      }

                      final doc = provider.items[index];
                      final data = doc.data();
                      final images = data['images'] ?? [];
                      final summary = data['summary'] ?? 'Lost Item';
                      final locality =
                          data['locality'] ??
                              data['address']?['locality'] ??
                              'Nearby area';

                      return _LostItemCard(
                        id: doc.id,
                        images: images,
                        summary: summary,
                        locality: locality,
                      );
                    },
                    childCount:
                    _loadingLocation ? 5 : provider.items.length + 1,
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

// ==========================================================
// LOST ITEM CARD
// ==========================================================

class _LostItemCard extends StatelessWidget {
  final String id;
  final List images;
  final String summary;
  final String locality;

  const _LostItemCard({
    required this.id,
    required this.images,
    required this.summary,
    required this.locality,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withOpacity(0.06),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (images.isNotEmpty)
            SizedBox(
              height: 180,
              child: ClipRRect(
                borderRadius:
                const BorderRadius.vertical(top: Radius.circular(20)),
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 2),
                  itemBuilder: (_, i) => CachedNetworkImage(
                    imageUrl: images[i],
                    fit: BoxFit.cover,
                    width: 240,
                  ),
                ),
              ),
            ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  summary,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.location_on,
                      size: 14,
                      color: scheme.onSurface.withOpacity(0.6),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        locality,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                icon: const Icon(Icons.check_circle_outline),
                label: const Text("I Found This Item"),
                onPressed: () {
                  debugPrint("Found item clicked: $id");
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ==========================================================
// SHIMMER CARD (THEME AWARE)
// ==========================================================

class _ShimmerLostItemCard extends StatelessWidget {
  const _ShimmerLostItemCard();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        children: [
          _shimmerBox(context, height: 180, radius: 20),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _shimmerBox(context, height: 16),
                const SizedBox(height: 8),
                _shimmerBox(context, height: 12, width: 150),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _shimmerBox(context, height: 40, radius: 14),
          ),
        ],
      ),
    );
  }

  Widget _shimmerBox(
      BuildContext context, {
        double height = 14,
        double width = double.infinity,
        double radius = 8,
      }) {
    final scheme = Theme.of(context).colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 800),
      curve: Curves.easeInOut,
      height: height,
      width: width,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: LinearGradient(
          colors: [
            scheme.surfaceVariant,
            scheme.surfaceVariant.withOpacity(0.7),
            scheme.surfaceVariant,
          ],
        ),
      ),
    );
  }
}

// ==========================================================
// RADIUS HEADER (THEME AWARE)
// ==========================================================

class _RadiusHeaderDelegate extends SliverPersistentHeaderDelegate {
  final double radiusKm;
  final ValueChanged<double> onChanged;

  _RadiusHeaderDelegate({
    required this.radiusKm,
    required this.onChanged,
  });

  @override
  double get maxExtent => 164;

  @override
  double get minExtent => 0;

  @override
  Widget build(
      BuildContext context,
      double shrinkOffset,
      bool overlapsContent,
      ) {
    final scheme = Theme.of(context).colorScheme;
    final progress = (1 - shrinkOffset / maxExtent).clamp(0.0, 1.0);

    return Opacity(
      opacity: progress,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 14),
          decoration: BoxDecoration(
            color: scheme.surface,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: scheme.shadow.withOpacity(0.06),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "Search Radius",
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: scheme.onSurface,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                "${radiusKm.toInt()} km around you",
                style: TextStyle(
                  fontSize: 13,
                  color: scheme.onSurface.withOpacity(0.6),
                ),
              ),
              const SizedBox(height: 10),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 6,
                  activeTrackColor: scheme.primary,
                  inactiveTrackColor:
                  scheme.onSurface.withOpacity(0.2),
                  thumbColor: scheme.primary,
                  valueIndicatorColor: scheme.primary,
                  valueIndicatorTextStyle:
                  TextStyle(color: scheme.onPrimary),
                ),
                child: Slider(
                  value: radiusKm,
                  min: 12,
                  max: 30,
                  divisions: 18,
                  label: "${radiusKm.toInt()} km",
                  onChanged: onChanged,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _RadiusHeaderDelegate oldDelegate) {
    return oldDelegate.radiusKm != radiusKm;
  }
}
