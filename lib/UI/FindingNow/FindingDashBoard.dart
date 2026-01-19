import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dashfindai/UI/FindingNow/SearchHistory.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../BusinessLogic/LatestItemProvider.dart';
import '../../BusinessLogic/simillar_items_provider.dart';
import '../../Utils/ClaimItem.dart';
import '../../Utils/FindingCard.dart';
import '../../Utils/ReverseTimmer.dart';
// ... existing imports ...

class SimilarItemsView extends StatefulWidget {
  const SimilarItemsView({super.key});

  @override
  State<SimilarItemsView> createState() => _SimilarItemsViewState();
}

class _SimilarItemsViewState extends State<SimilarItemsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _initSequence());
  }

  Future<void> _initSequence() async {
    if (!mounted) return;
    final latestProvider = context.read<LatestItemProvider>();
    await latestProvider.fetchLatestUserItem();

    if (mounted && latestProvider.latestItem != null) {
      context
          .read<SimilarItemsProvider>()
          .scanForSimilarItems(latestProvider.latestItem);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        title: Text(
          'Currently Finding',
          style: TextStyle(fontSize: 20, color: scheme.onSurface),
        ),
        backgroundColor: scheme.surface,
        elevation: 0,
        actions: [
          GestureDetector(
            onTap: (){
              Navigator.push(context, MaterialPageRoute(builder: (_)=> const HistoryScreen()));
            },
              child: Icon(Icons.history)),
          SizedBox(width: 10,)
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _initSequence,
        color: scheme.primary,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            /// 1. TOP SECTION: MAP & SCAN BAR
            Consumer<LatestItemProvider>(
              builder: (_, prov, __) {
                // If still loading the user's item, show map shimmer
                if (prov.isLoading) {
                  return const SliverToBoxAdapter(
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: _MapShimmer(),
                    ),
                  );
                }

                // If finished and no item is found
                if (prov.latestItem == null) {
                  return SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 80, horizontal: 40),
                      child: Column(
                        children: [
                          Icon(Icons.search, size: 60, color: scheme.outlineVariant),
                          const SizedBox(height: 16),
                          const Text(
                            "You have not listed any item to find yet",
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                // If item exists, show Header and Scan Bar
                return SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: _buildReferenceHeader(prov.latestItem!),
                      ),
                      _buildScanStatusSection(context),
                    ],
                  ),
                );
              },
            ),

            /// 2. RESULTS SECTION: SHIMMER OR ACTUAL CARDS
            Consumer2<SimilarItemsProvider, LatestItemProvider>(
              builder: (context, similarProv, latestProv, __) {
                // Hide results if no item listed
                if (latestProv.latestItem == null) return const SliverToBoxAdapter(child: SizedBox.shrink());

                // SHOW SHIMMER WHILE SCANNING
                if (similarProv.isScanning) {
                  return const _GridShimmer();
                }

                if (similarProv.error != null) {
                  return SliverToBoxAdapter(
                    child: _buildErrorState(context, similarProv, latestProv.latestItem),
                  );
                }

                return _buildResultsSection(
                  context,
                  similarProv.similarItems,
                  latestProv.latestItem ?? {},
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  /// Helper to build the Scan Progress text and bar
  Widget _buildScanStatusSection(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Consumer<SimilarItemsProvider>(
      builder: (_, scanProv, __) {
        if (scanProv.isScanning) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "DashFind AI doing a Quick Scan",
                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: scheme.onSurface),
                ),
                const SizedBox(height: 6),
                const _GradientScanBar(),
                const SizedBox(height: 8),
                const ScanCountdown(isActive: true),
              ],
            ),
          );
        }

        if (scanProv.similarItems.isNotEmpty) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Text(
              "AI Matches",
              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: scheme.onSurface),
            ),
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _buildResultsSection(BuildContext context, List<dynamic> items, Map<String, dynamic> latestItem) {
    final scheme = Theme.of(context).colorScheme;

    if (items.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 60),
          child: Column(
            children: [
              Icon(Icons.search_off, size: 40, color: scheme.outline),
              const SizedBox(height: 10),
              const Text("No results yet, we’ll try to find it soon"),
              const SizedBox(height: 20),
              FilledButton.icon(
                onPressed: () => context.read<SimilarItemsProvider>().scanForSimilarItems(latestItem),
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text("Scan Again"),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.75,
        ),
        delegate: SliverChildBuilderDelegate(
              (context, index) => _MatchCard(
            item: Map<String, dynamic>.from(items[index]),
            latestItem: latestItem,
          ),
          childCount: items.length,
        ),
      ),
    );
  }

  // --- Helpers ---
  GeoPoint _parseGeoPoint(dynamic raw) {
    if (raw is GeoPoint) return raw;
    if (raw is Map) {
      final lat = raw['latitude'];
      final lng = raw['longitude'];
      if (lat is num && lng is num) return GeoPoint(lat.toDouble(), lng.toDouble());
    }
    return const GeoPoint(0, 0);
  }

  Widget _buildReferenceHeader(Map<String, dynamic> item) {
    final images = item['images'] as List?;
    return FindingItemCardMap(

      imageUrl: images != null && images.isNotEmpty ? images.first : null,
      summary: item['summary'] ?? 'No description',
      location: _parseGeoPoint(item['location']), type: item['type'] ?? 'Not mentioned',
    );
  }

  Widget _buildErrorState(BuildContext context, SimilarItemsProvider provider, Map<String, dynamic>? item) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.error_outline, size: 40, color: Colors.redAccent),
            const SizedBox(height: 12),
            const Text("Scan failed. Check connection."),
            TextButton(onPressed: () => provider.scanForSimilarItems(item), child: const Text("Retry")),
          ],
        ),
      ),
    );
  }
}

/// ---------------- NEW: GRID SHIMMER ----------------

class _GridShimmer extends StatelessWidget {
  const _GridShimmer();

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.75,
        ),
        delegate: SliverChildBuilderDelegate(
              (context, index) => Shimmer.fromColors(
            baseColor: Theme.of(context).colorScheme.surfaceContainerHighest,
            highlightColor: Theme.of(context).colorScheme.surfaceVariant.withOpacity(0.5),
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          childCount: 4, // Show 4 skeleton cards
        ),
      ),
    );
  }
}

// ... Keep your _MapShimmer, _GradientScanBar, and _MatchCard as they were ...
/// ---------------- MAP SHIMMER ----------------


class _MapShimmer extends StatelessWidget {
  const _MapShimmer();

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    // Base & highlight colors adapt to theme automatically
    final baseColor = scheme.surfaceContainerHighest;
    final highlightColor = scheme.surfaceVariant.withOpacity(0.6);

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Shimmer.fromColors(
        baseColor: baseColor,
        highlightColor: highlightColor,
        period: const Duration(milliseconds: 1400),
        child: Container(
          height: 220,
          width: double.infinity,
          decoration: BoxDecoration(
            color: baseColor,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      ),
    );
  }
}


/// ---------------- GRADIENT SCAN BAR ----------------

class _GradientScanBar extends StatefulWidget {
  const _GradientScanBar();

  @override
  State<_GradientScanBar> createState() => _GradientScanBarState();
}

class _GradientScanBarState extends State<_GradientScanBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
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

    return SizedBox(
      height: 6,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          return ShaderMask(
            shaderCallback: (bounds) {
              return LinearGradient(
                colors: const [
                  Color(0xFF3B82F6),
                  Color(0xFF8B5CF6),
                  Color(0xFFEC4899),
                ],
                stops: [
                  _controller.value - 0.3,
                  _controller.value,
                  _controller.value + 0.3,
                ],
              ).createShader(bounds);
            },
            child: LinearProgressIndicator(
              backgroundColor:
              scheme.surfaceContainerHighest.withOpacity(0.6),
            ),
          );
        },
      ),
    );
  }
}

/// ---------------- MATCH CARD ----------------
class _MatchCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final Map<String, dynamic> latestItem;

  const _MatchCard({
    required this.item,
    required this.latestItem,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final images = item['images'] as List?;
    final String? imageUrl =
    (images != null && images.isNotEmpty) ? images[0] : null;

    final String description = item['summary'] ?? 'No details available';
    final String type = item['type'] ?? '';

    /// -------- Button Text ----------
    final String buttonText =
    (type == "lost_item" || type == "lost_item_prompt")
        ? "Report to owner"
        : "View and Claim";

    /// -------- Button Color ----------
    final Color buttonColor =
    (type == "lost_item" || type == "lost_item_prompt")
        ? Colors.green // for reporting
        : Colors.blue;         // default claim button

    return Container(
      decoration: BoxDecoration(
        color: scheme.surfaceContainer ?? scheme.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant.withOpacity(0.5)),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withOpacity(0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          /// IMAGE
          Expanded(
            flex: 5,
            child: ClipRRect(
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(19),
              ),
              child: _HeroImage(imageUrl: imageUrl),
            ),
          ),

          /// CONTENT
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item['summary'] ?? 'No Title',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                    color: scheme.onSurface,
                  ),
                ),
                const SizedBox(height: 4),

                Text(
                  description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface.withOpacity(0.6),
                    fontSize: 11,
                  ),
                ),
                const SizedBox(height: 12),

                /// BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 36,
                  child: FilledButton(
                    onPressed: () {
                      showModalBottomSheet(
                        context: context,
                        isScrollControlled: true,
                        backgroundColor: scheme.surface,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                        builder: (_) => ClaimBottomSheet(
                          item: item,
                          Lostitem: latestItem,
                        ),
                      );
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: buttonColor,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      padding: EdgeInsets.zero,
                    ),
                    child: Text(
                      buttonText,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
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


class _HeroImage extends StatelessWidget {
  final String? imageUrl;
  const _HeroImage({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return imageUrl == null
        ? Container(
      color: scheme.surfaceContainerHighest,
      child: Icon(Icons.image_not_supported,
          color: scheme.onSurface.withOpacity(0.2)),
    )
        : CachedNetworkImage(
      imageUrl: imageUrl!,
      fit: BoxFit.cover,
    );
  }
}
