import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../Utils/ChatTile.dart';
import '../../Utils/SafetyNoteHeader.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser!.uid;

    return Column(
      children: [
        AppBar(
          centerTitle: false,
          automaticallyImplyLeading: false,
          elevation: 0,
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          title: const Text(
            "Connect",
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ),

        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('chats')
                .where('users', arrayContains: uid)
                .orderBy('lastMessageTime', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }

              final chats = snapshot.data?.docs ?? [];

              return CustomScrollView(
                slivers: [
                  /// ✅ Header that hides on scroll down
                  /// ✅ Reappears on scroll up
                  /// ✅ Does NOT reserve height
                  SliverPersistentHeader(
                    floating: true,
                    pinned: false,
                    delegate: SafetyNoteHeader(),
                  ),

                  if (chats.isEmpty)
                    const SliverFillRemaining(
                      hasScrollBody: false,
                      child: Center(
                        child: Text("No conversations yet"),
                      ),
                    )
                  else
                    SliverList.separated(
                      itemCount: chats.length,
                      separatorBuilder: (_, __) => const Divider(height: 0),
                      itemBuilder: (context, index) {
                        final data =
                        chats[index].data() as Map<String, dynamic>;

                        final List users = (data['users'] as List?) ?? [];
                        final uniqueUsers = users.toSet().toList();
                        final bool isSelfChat = uniqueUsers.length == 1;

                        return ChatTile(
                          chatId: data['chatId'],
                          isSelfChat: isSelfChat,
                          otherUserId: isSelfChat
                              ? null
                              : uniqueUsers.firstWhere((e) => e != uid),
                          lastMessage: data['lastMessage'] ?? '',
                          unreadCount:
                          ((data['unread'] ?? {})[uid] ?? 0) as int,
                          lostItemId: data['lostItemId'],
                          foundItemId: data['foundItemId'],
                        );
                      },
                    ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}
