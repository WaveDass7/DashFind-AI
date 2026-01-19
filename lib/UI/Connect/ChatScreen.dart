import 'dart:async';
import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/gestures.dart'; // For Links
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../Utils/ChatAppBar.dart';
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
  final FocusNode _focusNode = FocusNode();

  Map<String, dynamic>? replyTo;
  bool _isUploading = false;
  bool _showHeader = true; // Header visibility state

  @override
  void initState() {
    super.initState();
    // Hide header when typing starts
    _focusNode.addListener(() {
      if (_focusNode.hasFocus) {
     //   setState(() => _showHeader = false);
      } else {
      //  setState(() => _showHeader = true);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _handleScrollDirection(ScrollDirection direction) {
    if (direction == ScrollDirection.reverse && _showHeader) {
     // setState(() => _showHeader = false);
    } else if (direction == ScrollDirection.forward && !_showHeader) {
     // setState(() => _showHeader = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.background,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(64),
        child: ChatUserAppBar(chatId: widget.chatId),
      ),
      body: Column(
        children: [


         ItemHeader(chatId: widget.chatId),


          // 2. ISOLATED Message List (Prevents reload on setstate)
          Expanded(
            child: MessageList(
              chatId: widget.chatId,
              onScroll: _handleScrollDirection, // Pass scroll events up
              onReply: (msg) => setState(() => replyTo = msg),
            ),
          ),

          // Uploading Bar
          if (_isUploading)
            LinearProgressIndicator(color: scheme.primary, backgroundColor: scheme.surfaceVariant, minHeight: 2),

          // Reply Preview
          if (replyTo != null)
            ReplyPreview(replyTo!, onCancel: () => setState(() => replyTo = null)),

          _InputBar(),
        ],
      ),
    );
  }

  Widget _InputBar() {
    final scheme = Theme.of(context).colorScheme;

    return SafeArea(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
        decoration: BoxDecoration(
          color: scheme.surface,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, -2),
            )
          ],
        ),
        child: Row(
          children: [
            IconButton(
              icon: Icon(Icons.attach_file_rounded, color: scheme.primary),
              onPressed: _showAttachmentOptions,
            ),
            Expanded(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                minLines: 1,
                maxLines: 4,
                style: TextStyle(color: scheme.onSurface),
                decoration: InputDecoration(
                  hintText: "Message...",
                  hintStyle: TextStyle(color: scheme.onSurface.withOpacity(0.5)),
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest.withOpacity(0.5),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  isDense: true,
                ),
              ),
            ),
            IconButton(
              icon: Icon(Icons.send_rounded, color: scheme.primary),
              onPressed: _sendText,
            ),
          ],
        ),
      ),
    );
  }

  // --- Attachments & Logic ---
  void _showAttachmentOptions() {
    _focusNode.unfocus();

    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: false, // helps shrink height
      builder: (ctx) => Theme(
        data: theme,
        child: Column(
          mainAxisSize: MainAxisSize.min,   // ← THIS makes the sheet small
          children: [
            Container(
              padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
              decoration: BoxDecoration(
                color: scheme.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _attachOption(
                    Icons.image,
                    "Gallery",
                        () => _pickImage(ImageSource.gallery),
                    iconColor: scheme.primary,
                    labelColor: scheme.onSurfaceVariant,
                  ),
                  _attachOption(
                    Icons.camera_alt,
                    "Camera",
                        () => _pickImage(ImageSource.camera),
                    iconColor: scheme.primary,
                    labelColor: scheme.onSurfaceVariant,
                  ),
                  _attachOption(
                    Icons.location_on,
                    "Current Location",
                    _sendLocation,
                    iconColor: scheme.primary,
                    labelColor: scheme.onSurfaceVariant,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _attachOption(
      IconData icon,
      String label,
      VoidCallback onTap, {
        required Color iconColor,
        required Color labelColor,
      }) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () {
        Navigator.pop(context);   // ← close the sheet
        onTap();                  // ← then trigger action
      },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.12),   // soft tinted bg
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 28,
              color: iconColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: labelColor,
            ),
          ),
        ],
      ),
    );
  }



  Future<void> _pickImage(ImageSource source) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: source, imageQuality: 70);

    if (image != null) {
      setState(() => _isUploading = true);
      try {
        String fileName = DateTime.now().millisecondsSinceEpoch.toString();
        Reference ref = FirebaseStorage.instance.ref().child('chats/${widget.chatId}/$fileName');
        await ref.putFile(File(image.path));
        String imageUrl = await ref.getDownloadURL();
        await _sendMessage(type: 'image', text: 'Sent an image', extraData: {'imageUrl': imageUrl});
      } catch (e) {
        if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
      } finally {
        if(mounted) setState(() => _isUploading = false);
      }
    }
  }

  Future<void> _sendLocation() async {
    setState(() => _isUploading = true);
    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }
      Position position = await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
      await _sendMessage(
        type: 'location',
        text: 'Shared a location',
        extraData: {'latitude': position.latitude, 'longitude': position.longitude},
      );
    } catch (e) {
      if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if(mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _sendText() async {
    if (_controller.text.trim().isEmpty) return;
    await _sendMessage(type: 'text', text: _controller.text.trim());
    _controller.clear();
  }

  Future<void> _sendMessage({required String type, required String text, Map<String, dynamic>? extraData}) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final Map<String, dynamic> data = {
      "senderId": uid,
      "text": text,
      "type": type,
      "replyTo": replyTo,
      "likedBy": [],
      "createdAt": FieldValue.serverTimestamp(),
      "seenBy": [uid],
    };
    if (extraData != null) data.addAll(extraData);
    await FirebaseFirestore.instance.collection('chats').doc(widget.chatId).collection('messages').add(data);
    setState(() => replyTo = null);
  }
}

// ---------------------------------------------------------------------------
// 3. SEPARATE MESSAGE LIST WIDGET (Crucial for Performance)
// ---------------------------------------------------------------------------

class MessageList extends StatelessWidget {
  final String chatId;
  final Function(ScrollDirection) onScroll;
  final Function(Map<String, dynamic>) onReply;

  const MessageList({
    super.key,
    required this.chatId,
    required this.onScroll,
    required this.onReply,
  });

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final scheme = Theme.of(context).colorScheme;

    // NotificationListener detects scroll without needing a controller listener
    return NotificationListener<UserScrollNotification>(
      onNotification: (notification) {
        onScroll(notification.direction);
        return true;
      },
      child: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator(color: scheme.primary));
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Text("No messages yet", style: TextStyle(color: scheme.onSurface.withOpacity(0.6))),
            );
          }

          final msgs = snapshot.data!.docs;

          return ListView.builder(
            reverse: true,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            itemCount: msgs.length,
            // Add CacheExtent to keep images in memory when scrolling
            cacheExtent: 500,
            itemBuilder: (_, i) {
              final doc = msgs[i];
              final msg = doc.data() as Map<String, dynamic>;
              final isMe = msg['senderId'] == uid;

              if (!isMe) _markMessageAsSeen(doc, uid, chatId);

              return GestureDetector(
                onDoubleTap: () => _likeMessage(doc.id),
                onLongPress: () => onReply(msg),
                child: AdvancedChatBubble(
                  msg: msg,
                  isMe: isMe,
                  scheme: scheme,
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _likeMessage(String id) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    await FirebaseFirestore.instance.collection('chats').doc(chatId).collection('messages').doc(id).update({
      "likedBy": FieldValue.arrayUnion([uid]),
    });
  }

  Future<void> _markMessageAsSeen(DocumentSnapshot doc, String uid, String chatId) async {
    final data = doc.data() as Map<String, dynamic>;
    final List seenBy = data['seenBy'] ?? [];
    if (!seenBy.contains(uid)) {
      Future.microtask(() {
        FirebaseFirestore.instance
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .doc(doc.id)
            .update({"seenBy": FieldValue.arrayUnion([uid])});
      });
    }
  }
}

// ---------------------------------------------------------------------------
// 4. Advanced Chat Bubble with LINK DETECTION
// ---------------------------------------------------------------------------

class AdvancedChatBubble extends StatelessWidget {
  final Map<String, dynamic> msg;
  final bool isMe;
  final ColorScheme scheme;

  const AdvancedChatBubble({
    super.key,
    required this.msg,
    required this.isMe,
    required this.scheme,
  });

  @override
  Widget build(BuildContext context) {
    final type = msg['type'] ?? 'text';
    final timestamp = msg['createdAt'] as Timestamp?;
    final String timeStr = timestamp != null ? DateFormat('h:mm a').format(timestamp.toDate()) : "Sending...";
    final bool isSeen = (msg['seenBy'] ?? []).length > 1;

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 2),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: isMe ? scheme.primary : scheme.surfaceContainerHighest,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(16),
            topRight: const Radius.circular(16),
            bottomLeft: isMe ? const Radius.circular(16) : Radius.zero,
            bottomRight: isMe ? Radius.zero : const Radius.circular(16),
          ),
        ),
        child: Padding(
          padding: type == 'text'
              ? const EdgeInsets.fromLTRB(12, 8, 12, 6)
              : const EdgeInsets.all(4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (msg['replyTo'] != null)
                Container(
                  padding: const EdgeInsets.all(8),
                  margin: const EdgeInsets.only(bottom: 8),
                  decoration: BoxDecoration(color: Colors.black12, borderRadius: BorderRadius.circular(8)),
                  child: Text(
                    "Replying to: ${msg['replyTo']['text']}",
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: isMe ? scheme.onPrimary : scheme.onSurface),
                  ),
                ),

              _buildContent(type, context),

              const SizedBox(height: 4),
              Row(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if ((msg['likedBy'] as List).isNotEmpty)
                    const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.favorite, size: 12, color: Colors.redAccent)),
                  Text(timeStr, style: TextStyle(fontSize: 10, color: (isMe ? scheme.onPrimary : scheme.onSurface).withOpacity(0.7))),
                  if (isMe) ...[
                    const SizedBox(width: 4),
                    Icon(Icons.done_all, size: 14, color: isSeen ? Colors.blueAccent.shade100 : scheme.onPrimary.withOpacity(0.6))
                  ]
                ],
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(String type, BuildContext context) {
    final textColor = isMe ? scheme.onPrimary : scheme.onSurface;

    if (type == 'image') {
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: CachedNetworkImage(
          imageUrl: msg['imageUrl'],
          placeholder: (context, url) => Container(height: 200, width: double.infinity, color: Colors.black12),
          errorWidget: (context, url, error) => const Icon(Icons.error),
          fit: BoxFit.cover,
        ),
      );
    } else if (type == 'location') {
      return GestureDetector(
        onTap: () async {
          final uri = Uri.parse("https://www.google.com/maps/search/?api=1&query=${msg['latitude']},${msg['longitude']}");
          if (await canLaunchUrl(uri)) await launchUrl(uri);
        },
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Container(
            color: Colors.grey[300],
            height: 150,
            width: double.infinity,
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.location_on, size: 40, color: Colors.redAccent),
                  const SizedBox(height: 4),
                  Text("View Location", style: TextStyle(color: Colors.black54, fontSize: 12))
                ],
              ),
            ),
          ),
        ),
      );
    }

    // 5. CUSTOM LINK TEXT WIDGET
    return LinkText(
      text: msg['text'],
      style: TextStyle(color: textColor, fontSize: 16),
      linkColor: isMe ? Colors.white : Colors.blueAccent, // White links on blue bubble
    );
  }
}

// ---------------------------------------------------------------------------
// 5. Custom Link Detector (No extra packages)
// ---------------------------------------------------------------------------

class LinkText extends StatelessWidget {
  final String text;
  final TextStyle style;
  final Color linkColor;

  const LinkText({super.key, required this.text, required this.style, required this.linkColor});

  @override
  Widget build(BuildContext context) {
    final List<String> words = text.split(RegExp(r'(?=\s+)')); // Split but keep delimiters

    return RichText(
      text: TextSpan(
        children: words.map((word) {
          final trimmed = word.trim();
          if (trimmed.startsWith('http') || trimmed.startsWith('www.') || trimmed.endsWith('.com')) {
            return TextSpan(
              text: word,
              style: style.copyWith(color: linkColor, decoration: TextDecoration.underline),
              recognizer: TapGestureRecognizer()
                ..onTap = () async {
                  final url = trimmed.startsWith('http') ? trimmed : 'https://$trimmed';
                  final uri = Uri.parse(url);
                  if (await canLaunchUrl(uri)) await launchUrl(uri);
                },
            );
          }
          return TextSpan(text: word, style: style);
        }).toList(),
      ),
    );
  }
}