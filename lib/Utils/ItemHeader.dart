import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

import 'otp_header.dart';

class ItemHeader extends StatelessWidget {
  final String chatId;
  const ItemHeader({super.key, required this.chatId});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance.collection('chats').doc(chatId).get(),
      builder: (context, chatSnap) {
        if (!chatSnap.hasData || chatSnap.data!.data() == null) {
          return const SizedBox();
        }

        final chat = chatSnap.data!.data() as Map<String, dynamic>;

        return FutureBuilder<List<_ItemData>>(
          future: _loadItems(chat['lostItemId'], chat['foundItemId']),
          builder: (context, itemSnap) {
            if (!itemSnap.hasData) return const SizedBox(height: 70);

            final items = itemSnap.data!;
            final lost = items.isNotEmpty ? items[0] : null;
            final found = items.length > 1 ? items[1] : null;

            final summary = lost?.summary ?? found?.summary ?? "Item details";

            return Container(
              margin: const EdgeInsets.fromLTRB(12, 8, 12, 8),
              padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: scheme.shadow.withOpacity(0.08),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  )
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // 🔹 TOP ROW
                  Row(
                    children: [
                      _StackedImages(
                        lostImage: lost?.image,
                        foundImage: found?.image,
                      ),
                      const SizedBox(width: 10),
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

                  // ⚠️ SAFETY NOTE — clean + curved
                  Container(
                    padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
                    decoration: BoxDecoration(
                      color: scheme.errorContainer.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.warning_amber_rounded,
                          size: 16,
                          color: Colors.yellow,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            "Share the OTP during handover. Enter the correct OTP to verify and mark the item as returned.",
                            style: TextStyle(
                              fontSize: 11.5,
                              height: 1.25,
                              color: scheme.onSurface.withOpacity(0.75),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  ChatOtpHeader(
                    chatId: chatId,
                    lostItemId: chat['lostItemId'],
                    foundItemId: chat['foundItemId'],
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
  Future<List<_ItemData>> _loadItems(String? lostId, String? foundId) async {
    final List<_ItemData> result = [];

    Future<void> load(String? id) async {
      if (id == null) return;

      final doc = await FirebaseFirestore.instance
          .collection('all_items')
          .doc(id)
          .get();

      if (doc.data() == null) return;
      final data = doc.data()!;

      result.add(
        _ItemData(
          image: (data['images'] is List && data['images'].isNotEmpty)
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

class _ItemData {
  final String? image;
  final String? summary;
  _ItemData({this.image, this.summary});
}

class _StackedImages extends StatelessWidget {
  final String? lostImage;
  final String? foundImage;

  const _StackedImages({this.lostImage, this.foundImage});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 46,
      height: 46,
      child: Stack(
        children: [
          Positioned(
            left: 4,
            top: 4,
            child: _CircleImage(
              imageUrl: lostImage ?? foundImage,
              scheme: scheme,
              size: 38,
            ),
          ),
          _CircleImage(
            imageUrl: foundImage ?? lostImage,
            scheme: scheme,
            size: 38,
          ),
        ],
      ),
    );
  }
}

class _CircleImage extends StatelessWidget {
  final String? imageUrl;
  final ColorScheme scheme;
  final double size;

  const _CircleImage({
    required this.imageUrl,
    required this.scheme,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      shape: const CircleBorder(),
      elevation: 3,
      color: scheme.surface,
      child: ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: imageUrl != null
              ? CachedNetworkImage(
            imageUrl: imageUrl!,
            fit: BoxFit.cover,
            placeholder: (_, __) =>
                Container(color: scheme.surfaceVariant),
            errorWidget: (_, __, ___) =>
                Icon(Icons.inventory_2, color: scheme.onSurfaceVariant),
          )
              : Icon(
            Icons.inventory_2,
            size: size * 0.45,
            color: scheme.onSurfaceVariant,
          ),
        ),
      ),
    );
  }
}
