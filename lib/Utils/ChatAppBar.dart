import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ChatUserAppBar extends StatelessWidget {
  final String chatId;

  const ChatUserAppBar({
    super.key,
    required this.chatId,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return FutureBuilder<DocumentSnapshot>(
      future: FirebaseFirestore.instance
          .collection('chats')
          .doc(chatId)
          .get(),
      builder: (context, chatSnap) {
        if (!chatSnap.hasData || chatSnap.data!.data() == null) {
          return AppBar(title: const Text("Chat"));
        }

        final chat =
        chatSnap.data!.data() as Map<String, dynamic>;

        final List users = (chat['users'] as List?) ?? [];

        /// Opposite user OR self fallback
        final String userId = users.firstWhere(
              (e) => e != uid,
          orElse: () => uid,
        );

        return StreamBuilder<DocumentSnapshot>(
          stream: FirebaseFirestore.instance
              .collection('Users')
              .doc(userId)
              .snapshots(),
          builder: (context, userSnap) {
            if (!userSnap.hasData ||
                userSnap.data!.data() == null) {
              return AppBar(title: const Text("Chat"));
            }

            final user =
            userSnap.data!.data() as Map<String, dynamic>;

            final String name = user['name'] ?? 'User';
            final String? imageUrl = user['profileImageUrl'];
            final int karma = user['good_karma'] ?? 0;

            return AppBar(
              backgroundColor: scheme.surface,
              foregroundColor: scheme.onSurface,
              elevation: 0,
              titleSpacing: 0,
              title: InkWell(
                onTap: () => _showUserBottomSheet(context, user),
                child: Row(
                  children: [
                    const SizedBox(width: 8),

                    /// Avatar
                    CircleAvatar(
                      radius: 20,
                      backgroundImage:
                      imageUrl != null && imageUrl.isNotEmpty
                          ? NetworkImage(imageUrl)
                          : null,
                      child: imageUrl == null
                          ? Text(name[0])
                          : null,
                    ),

                    const SizedBox(width: 12),

                    /// Name + Karma
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                        CrossAxisAlignment.start,
                        mainAxisAlignment:
                        MainAxisAlignment.center,
                        children: [
                          Text(
                            name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            "❤️ Good Karma $karma",
                            style: TextStyle(
                              fontSize: 12,
                              color: scheme.onSurface
                                  .withOpacity(0.6),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              /// ⋮ MENU
              actions: [
                PopupMenuButton<_ChatMenuAction>(
                  icon: const Icon(Icons.more_vert),
                  onSelected: (action) {
                    _handleMenuAction(
                      context,
                      action,
                      userId,
                    );
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(
                      value: _ChatMenuAction.block,
                      child: Text("Block user"),
                    ),
                    PopupMenuItem(
                      value: _ChatMenuAction.report,
                      child: Text("Report user"),
                    ),
                  ],
                ),
              ],
            );
          },
        );
      },
    );
  }

  // ─────────────────────────────────────────────
  // MENU HANDLER
  // ─────────────────────────────────────────────
  void _handleMenuAction(
      BuildContext context,
      _ChatMenuAction action,
      String userId,
      ) {
    switch (action) {
      case _ChatMenuAction.block:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User blocked")),
        );
        // 🔥 TODO: write block logic
        break;

      case _ChatMenuAction.report:
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("User reported")),
        );
        // 🔥 TODO: write report logic
        break;
    }
  }

  // ─────────────────────────────────────────────
  // PROFILE BOTTOM SHEET
  // ─────────────────────────────────────────────
  void _showUserBottomSheet(
      BuildContext context,
      Map<String, dynamic> user,
      ) {
    final scheme = Theme.of(context).colorScheme;

    final String name = user['name'] ?? 'User';
    final String? imageUrl = user['profileImageUrl'];
    final int karma = user['good_karma'] ?? 0;

    showModalBottomSheet(
      context: context,
      backgroundColor: scheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(24),
        ),
      ),
      builder: (_) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              /// Handle
              Container(
                width: 40,
                height: 4,
                margin:
                const EdgeInsets.only(bottom: 20),
                decoration: BoxDecoration(
                  color:
                  scheme.outline.withOpacity(0.4),
                  borderRadius:
                  BorderRadius.circular(10),
                ),
              ),

              /// Avatar
              CircleAvatar(
                radius: 48,
                backgroundImage:
                imageUrl != null && imageUrl.isNotEmpty
                    ? NetworkImage(imageUrl)
                    : null,
                child: imageUrl == null
                    ? Text(
                  name[0],
                  style:
                  const TextStyle(fontSize: 32),
                )
                    : null,
              ),

              const SizedBox(height: 16),

              /// Name
              Text(
                name,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),

              const SizedBox(height: 12),

              /// Karma
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: scheme.primaryContainer,
                  borderRadius:
                  BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.favorite,
                        size: 16,
                        color: scheme.primary),
                    const SizedBox(width: 6),
                    Text(
                      "Good Karma: $karma",
                      style: TextStyle(
                        color: scheme
                            .onPrimaryContainer,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
            ],
          ),
        );
      },
    );
  }
}

/// Menu enum (clean & type-safe)
enum _ChatMenuAction {
  block,
  report,
}
