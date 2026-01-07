import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../Utils/ChatAppBar.dart';
import '../../Utils/ChatScreen.dart';
import '../../Utils/ItemHeader.dart';
import '../../Utils/ReplyPreview.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  const ChatScreen({super.key, required this.chatId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _controller = TextEditingController();
  Map<String, dynamic>? replyTo;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final uid = FirebaseAuth.instance.currentUser!.uid;

    return Scaffold(
      backgroundColor: scheme.surface,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: ChatUserAppBar(chatId: widget.chatId),
      ),
      body: Column(
        children: [
          ItemHeader(chatId: widget.chatId),

          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return Center(
                    child: CircularProgressIndicator(
                      color: scheme.primary,
                    ),
                  );
                }

                if (!snapshot.hasData ||
                    snapshot.data!.docs.isEmpty) {
                  return Center(
                    child: Text(
                      "No messages yet",
                      style: TextStyle(
                        color: scheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  );
                }

                final msgs = snapshot.data!.docs;

                return ListView.builder(
                  reverse: true,
                  padding:
                  const EdgeInsets.symmetric(vertical: 8),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) {
                    final msg =
                    msgs[i].data() as Map<String, dynamic>;

                    return GestureDetector(
                      onDoubleTap: () =>
                          _likeMessage(msgs[i].id),
                      onLongPress: () =>
                          setState(() => replyTo = msg),
                      child: ChatBubble(
                        msg: msg,
                        isMe: msg['senderId'] == uid,
                      ),
                    );
                  },
                );
              },
            ),
          ),

          if (replyTo != null)
            ReplyPreview(
              replyTo!,
              onCancel: () =>
                  setState(() => replyTo = null),
            ),

          _InputBar(),
        ],
      ),
    );
  }

  Widget _InputBar() {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Container(
        padding:
        const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        decoration: BoxDecoration(
          color: scheme.surface,
          border: Border(
            top: BorderSide(
              color: scheme.outline.withOpacity(0.2),
            ),
          ),
        ),
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.location_on,
                  color: scheme.primary),
              onPressed: _sendLocation,
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                style: TextStyle(color: scheme.onSurface),
                decoration: InputDecoration(
                  hintText: "Type message",
                  hintStyle: TextStyle(
                    color:
                    scheme.onSurface.withOpacity(0.5),
                  ),
                  filled: true,
                  fillColor: scheme.surfaceVariant,
                  border: OutlineInputBorder(
                    borderRadius:
                    BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding:
                  const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 10),
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.send,
                  color: scheme.primary),
              onPressed: _sendText,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _sendText() async {
    if (_controller.text.trim().isEmpty) return;

    final uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .add({
      "senderId": uid,
      "text": _controller.text.trim(),
      "type": "text",
      "replyTo": replyTo,
      "likedBy": [],
      "createdAt": FieldValue.serverTimestamp(),
      "seenBy": [uid],
    });

    _controller.clear();
    setState(() => replyTo = null);
  }

  Future<void> _likeMessage(String id) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    await FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId)
        .collection('messages')
        .doc(id)
        .update({
      "likedBy": FieldValue.arrayUnion([uid]),
    });
  }

  Future<void> _sendLocation() async {
    // Hook Geolocator here
  }
}
