import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../BusinessLogic/simillar_items_provider.dart';
import '../Utils/ClaimItem.dart';
import '../Utils/FindingCard.dart';
import '../Utils/FindingItemCard.dart';

// Changed to StatefulWidget to handle the one-time initialization
class SimilarItemsView extends StatefulWidget {
  const SimilarItemsView({super.key});

  @override
  State<SimilarItemsView> createState() => _SimilarItemsViewState();
}

class _SimilarItemsViewState extends State<SimilarItemsView> {
  @override
  void initState() {
    super.initState();
    // This schedules the fetch to happen immediately after the first frame is drawn.
    // It ensures context is fully available and doesn't mess with the build cycle.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<SimilarItemsProvider>().fetchItems();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Changed scheme.background to scheme.surface as background is deprecated in newer Flutter versions
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.background,
      appBar: AppBar(
        title: Text(
          'Currently Finding',
          style: TextStyle(
          //  fontWeight: FontWeight.bold,
            fontSize: 20,
            color: scheme.onSurface,
          ),
        ),
        centerTitle: false,
        elevation: 0,
        backgroundColor: scheme.surface,
        foregroundColor: scheme.onSurface,
      ),
      body: Consumer<SimilarItemsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return _buildLoadingState(context);
          }

          if (provider.error != null) {
            return _buildErrorState(context, provider);
          }

          return RefreshIndicator(
            onRefresh: provider.fetchItems,
            color: scheme.primary,
            child: CustomScrollView(
              slivers: [
                if (provider.latestItem != null)
                  _buildReferenceHeader(provider.latestItem!),

                _buildSectionTitle(context, 'Top Verified Matches'),

                _buildResultsGrid(context, provider.similarItems,provider.latestItem!),
              ],
            ),
          );
        },
      ),
    );
  }

  GeoPoint _parseGeoPoint(dynamic raw) {
    // Case 1: Already a GeoPoint
    if (raw is GeoPoint) {
      return raw;
    }

    // Case 2: Map-based formats
    if (raw is Map) {
      final dynamic lat =
          raw['latitude'] ??
              raw['lat'] ??
              raw['_latitude'];

      final dynamic lng =
          raw['longitude'] ??
              raw['lng'] ??
              raw['_longitude'];

      if (lat is num && lng is num) {
        return GeoPoint(lat.toDouble(), lng.toDouble());
      }
    }

    // Fail loudly (helps debugging bad data)
    throw Exception("Invalid location format: $raw");
  }



  // --- UI Components (The rest remains identical to your original code) ---


  Widget _buildReferenceHeader(Map<String, dynamic> item) {
    final images = item['images'] as List?;
    final imageUrl =
    (images != null && images.isNotEmpty) ? images[0] : null;

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: FindingItemCardMap(
          imageUrl: imageUrl,
          summary: item['summary'] ?? 'No description',
          location: _parseGeoPoint(item['location']), // ✅ FIXED
        ),
      ),
    );
  }




  Widget _buildSectionTitle(BuildContext context, String title) {
    final scheme = Theme.of(context).colorScheme;

    return SliverToBoxAdapter(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: scheme.onSurface,
          ),
        ),
      ),
    );
  }

  Widget _buildResultsGrid(BuildContext context, List<dynamic> items ,Map<String, dynamic> lastestitem) {
    final scheme = Theme.of(context).colorScheme;

    if (items.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 60),
          child: Center(
            child: Text(
              'No likely matches found.',
              style: TextStyle(color: scheme.onSurface.withOpacity(0.6)),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.75,
        ),
        delegate: SliverChildBuilderDelegate(
              (context, index) =>
              _MatchCard(item: Map<String, dynamic>.from(items[index]), latestItem: lastestitem,),
          childCount: items.length,
        ),
      ),
    );
  }

  Widget _buildLoadingState(BuildContext context) {
    return Center(
      child: CircularProgressIndicator(
        strokeWidth: 3,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _buildErrorState(BuildContext context, SimilarItemsProvider provider) {
    final scheme = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.error_outline, size: 48, color: Colors.redAccent),
            const SizedBox(height: 16),
            Text(
              provider.error!,
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurface),
            ),
            TextButton(
              onPressed: provider.fetchItems,
              child: Text(
                'Try Again',
                style: TextStyle(color: scheme.primary),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Keep your _MatchCard and _HeroImage classes exactly as they were below...

// =======================
// Match Card (Theme-aware only)
// =======================
class _MatchCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final Map<String, dynamic> latestItem;
  const _MatchCard({required this.item, required this.latestItem});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final images = item['images'] as List?;
    final imageUrl = (images != null && images.isNotEmpty) ? images[0] : null;
    // Inside _MatchCard build method
    final String description = item['summary'] ?? 'No details available'; // Changed from 'description'

// Calculate a display score from the 'distance' if available
// Since Cosine distance 0.0 is a 100% match:
    double distance = (item['distance'] ?? 0.5).toDouble();
    int displayScore = ((1 - distance) * 100).toInt().clamp(0, 100);

// ... then in your UI


    return InkWell(
      onTap: (){
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Theme.of(context).colorScheme.surface,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          builder: (_) => ClaimBottomSheet(item: item, Lostitem: latestItem,),
        );
      },
      child: Container(
        decoration: BoxDecoration(
          color: scheme.surface,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: scheme.shadow.withOpacity(0.06),
              blurRadius: 10,
              offset: const Offset(0, 4),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: Stack(
                children: [
                  ClipRRect(
                    borderRadius:
                    const BorderRadius.vertical(top: Radius.circular(20)),
                    child: _HeroImage(imageUrl: imageUrl),
                  ),
                  Positioned(
                    top: 10,
                    right: 10,
                    child: Container(
                      padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.black.withOpacity(0.6),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '${displayScore.toInt()}% Match',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 4,
              child: Padding(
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
                        height: 1.2,
                      ),
                    ),
                    const Spacer(),
                    Row(
                      children: [
                        Icon(Icons.calendar_today,
                            size: 12,
                            color: scheme.onSurface.withOpacity(0.5)),
                        const SizedBox(width: 4),
                        Text(
                          item['date'] ?? 'Recently',
                          style: TextStyle(
                            color: scheme.onSurface.withOpacity(0.5),
                            fontSize: 11,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Helper Widgets ---
class _HeroImage extends StatelessWidget {
  final String? imageUrl;
  const _HeroImage({this.imageUrl});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      height: double.infinity,
      child: imageUrl == null
          ? Container(
        color: scheme.surfaceVariant,
        child: Icon(Icons.broken_image_outlined,
            color: scheme.onSurface.withOpacity(0.4)),
      )
          : CachedNetworkImage(
        imageUrl: imageUrl!,
        fit: BoxFit.cover,
        placeholder: (_, __) =>
            Container(color: scheme.surfaceVariant),
        errorWidget: (_, __, ___) =>
        const Icon(Icons.error),
      ),
    );
  }
}
