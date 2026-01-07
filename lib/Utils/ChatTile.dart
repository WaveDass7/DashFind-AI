import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../UI/Connect/ChatScreen.dart';
import 'RotatingImages.dart';

class ChatTile extends StatelessWidget {
  final String chatId;
  final String? otherUserId;
  final String lastMessage;
  final int unreadCount;
  final bool isSelfChat;
  final String? lostItemId;
  final String? foundItemId;

  const ChatTile({
    super.key,
    required this.chatId,
    required this.lastMessage,
    required this.unreadCount,
    required this.isSelfChat,
    this.otherUserId,
    this.lostItemId,
    this.foundItemId,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final String displayUserId =
    isSelfChat ? uid : otherUserId!;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('Users')
          .doc(displayUserId)
          .snapshots(),
      builder: (context, snap) {
        if (!snap.hasData || snap.data!.data() == null) {
          return const SizedBox.shrink();
        }

        final user = snap.data!.data() as Map<String, dynamic>;
        final String name = user['name'] ?? 'User';
        final String? imageUrl = user['profileImageUrl'];
        final int karma = user['good_karma'] ?? 0;

        return InkWell(
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatScreen(chatId: chatId),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 12,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                /// 📦 LEFT: ITEM STACK ONLY
                StackedItemImageSwitcher(
                  lostItemId: lostItemId,
                  foundItemId: foundItemId,
                ),

                const SizedBox(width: 14),

                /// 📝 CENTER CONTENT
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      /// NAME ROW WITH AVATAR + KARMA
                      Row(
                        children: [
                          /// SMALL PROFILE PIC
                          _InlineAvatar(
                            imageUrl: imageUrl,
                            name: name,
                          ),

                          const SizedBox(width: 8),

                          /// NAME
                          Expanded(
                            child: Text(
                              isSelfChat ? "$name (You)" : name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                                color: scheme.onSurface,
                              ),
                            ),
                          ),

                          const SizedBox(width: 6),

                          /// KARMA
                          _KarmaChip(karma: karma),
                        ],
                      ),

                      const SizedBox(height: 6),

                      /// LAST MESSAGE
                      Text(
                        lastMessage.isNotEmpty
                            ? lastMessage
                            : isSelfChat
                            ? "Lost & found verification in progress"
                            : "Tap to start conversation",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13,
                          color:
                          scheme.onSurface.withOpacity(0.6),
                        ),
                      ),
                    ],
                  ),
                ),

                /// 🔔 UNREAD BADGE
                if (unreadCount > 0)
                  Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: _UnreadBadge(count: unreadCount),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// ─────────────────────────
/// INLINE PROFILE PIC (NEXT TO NAME)
/// ─────────────────────────
class _InlineAvatar extends StatelessWidget {
  final String? imageUrl;
  final String name;

  const _InlineAvatar({
    required this.imageUrl,
    required this.name,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      width: 22,
      height: 22,
      child: ClipOval(
        child: imageUrl != null && imageUrl!.isNotEmpty
            ? CachedNetworkImage(
          imageUrl: imageUrl!,
          fit: BoxFit.cover,
          placeholder: (_, __) =>
              Container(color: scheme.surfaceVariant),
          errorWidget: (_, __, ___) =>
              _FallbackAvatar(name: name),
        )
            : _FallbackAvatar(name: name),
      ),
    );
  }
}

class _FallbackAvatar extends StatelessWidget {
  final String name;

  const _FallbackAvatar({required this.name});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      color: scheme.primary.withOpacity(0.15),
      alignment: Alignment.center,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : "?",
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: scheme.primary,
        ),
      ),
    );
  }
}

/// ─────────────────────────
/// KARMA CHIP
/// ─────────────────────────
class _KarmaChip extends StatelessWidget {
  final int karma;

  const _KarmaChip({required this.karma});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 3,
      ),
      decoration: BoxDecoration(
        color: scheme.primary.withOpacity(0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.favorite,
              size: 13, color: Colors.red),
          const SizedBox(width: 4),
          Text(
            karma.toString(),
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: scheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

/// ─────────────────────────
/// UNREAD BADGE
/// ─────────────────────────
class _UnreadBadge extends StatelessWidget {
  final int count;

  const _UnreadBadge({required this.count});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: scheme.primary,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        count.toString(),
        style: const TextStyle(
          fontSize: 12,
          color: Colors.white,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}
