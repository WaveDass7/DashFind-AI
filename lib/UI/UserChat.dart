import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../Utils/ChatTile.dart';

class ChatListScreen extends StatelessWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final String uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      appBar: AppBar(title: const Text("Chats")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .where('users', arrayContains: uid)
            .orderBy('lastMessageTime', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return const Center(child: Text("Failed to load chats"));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No chats yet"));
          }

          final chats = snapshot.data!.docs;

          return ListView.separated(
            itemCount: chats.length,
            separatorBuilder: (_, __) => const Divider(height: 0),
            itemBuilder: (context, index) {
              final data =
              chats[index].data() as Map<String, dynamic>;

              final List users = (data['users'] as List?) ?? [];

              /// ✅ NEW LOGIC
              /// If only one unique user → self/system chat
              final uniqueUsers = users.toSet().toList();

              final bool isSelfChat = uniqueUsers.length == 1;

              return  ChatTile(
                chatId: data['chatId'],
                isSelfChat: isSelfChat,
                otherUserId:
                isSelfChat ? null : uniqueUsers.firstWhere((e) => e != uid),
                lastMessage: data['lastMessage'] ?? '',
                unreadCount: ((data['unread'] ?? {})[uid] ?? 0) as int,

                // 🔥 NEW
                lostItemId: data['lostItemId'],
                foundItemId: data['foundItemId'],
              );
            },
          );
        },
      ),
    );
  }
}
