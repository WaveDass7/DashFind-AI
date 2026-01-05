import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class ItemHeader extends StatelessWidget {
  final String chatId;
  const ItemHeader({super.key, required this.chatId});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .get(),
      builder: (context, chatSnap) {
        if (!chatSnap.hasData || chatSnap.data!.data() == null) {
          return const SizedBox();
        }

        final chat =
        chatSnap.data!.data() as Map<String, dynamic>;

        final String? lostItemId = chat['lostItemId'];
        final String? foundItemId = chat['foundItemId'];

        return FutureBuilder<List<_ItemData>>(
          future: _loadItems(lostItemId, foundItemId),
          builder: (context, itemSnap) {
            if (!itemSnap.hasData) {
              return const SizedBox(height: 80);
            }

            final items = itemSnap.data!;
            final lost = items.isNotEmpty ? items[0] : null;
            final found = items.length > 1 ? items[1] : null;

            final summary =
                lost?.summary ?? found?.summary ?? "Item details";

            return Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceVariant,
                border: Border(
                  bottom: BorderSide(
                    color: scheme.outline.withOpacity(0.2),
                  ),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  /// 🔹 TOP ROW (STACKED IMAGES + SUMMARY)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _StackedImages(
                        lostImage: lost?.image,
                        foundImage: found?.image,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          summary,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurface,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 12),

                  /// ⚠️ SAFETY NOTE
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: scheme.surface,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: scheme.error.withOpacity(0.3),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 18,
                          color: scheme.error,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            "Please confirm while returning or collecting that the items belong to you.\n\n"
                                "When giving away phones, always check the bill and verify the IMEI number.",
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurface.withOpacity(0.8),
                              height: 1.3,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  /// 🔹 LOAD LOST + FOUND ITEMS
  Future<List<_ItemData>> _loadItems(
      String? lostId,
      String? foundId,
      ) async {
    final List<_ItemData> result = [];

    Future<void> load(String? id) async {
      if (id == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('all_items')
          .doc(id)
          .get();

      final data = doc.data();
      if (data == null) return;

      result.add(
        _ItemData(
          image: (data['images'] is List &&
              data['images'].isNotEmpty)
              ? data['images'][0]
              : null,
          summary: data['summary'],
        ),
      );
    }

    await load(lostId);
    await load(foundId);

    return result;
  }
}

/// ===============================
/// SMALL HELPER MODELS & WIDGETS
/// ===============================

class _ItemData {
  final String? image;
  final String? summary;

  _ItemData({this.image, this.summary});
}

class _StackedImages extends StatelessWidget {
  final String? lostImage;
  final String? foundImage;

  const _StackedImages({
    this.lostImage,
    this.foundImage,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 52,
      height: 52,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: 4,
            top: 4,
            child: _CircleImage(
              imageUrl: lostImage ?? foundImage,
              scheme: scheme,
              elevation: 2,
            ),
          ),
          _CircleImage(
            imageUrl: foundImage ?? lostImage,
            scheme: scheme,
            elevation: 5,
          ),
        ],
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
    required this.elevation,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      elevation: elevation,
      shape: const CircleBorder(),
      color: scheme.surface,
      child: SizedBox(
        width: 44,
        height: 44,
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
