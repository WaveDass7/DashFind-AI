import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class ChatBubble extends StatelessWidget {
  final Map<String, dynamic> msg;
  final bool isMe;

  const ChatBubble({
    super.key,
    required this.msg,
    required this.isMe,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    final bubbleColor =
    isMe ? scheme.primary : scheme.surfaceVariant;

    final textColor =
    isMe ? scheme.onPrimary : scheme.onSurface;

    return Align(
      alignment:
      isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin:
        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        padding: const EdgeInsets.all(10),
        constraints: BoxConstraints(
          maxWidth:
          MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft:
            Radius.circular(isMe ? 14 : 0),
            bottomRight:
            Radius.circular(isMe ? 0 : 14),
          ),
        ),
        child: Column(
          crossAxisAlignment: isMe
              ? CrossAxisAlignment.end
              : CrossAxisAlignment.start,
          children: [
            if (msg['replyTo'] != null)
              Container(
                padding: const EdgeInsets.all(6),
                margin: const EdgeInsets.only(bottom: 6),
                decoration: BoxDecoration(
                  color: scheme.surface.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  msg['replyTo']['text'] ?? '',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: textColor.withOpacity(0.8),
                  ),
                ),
              ),

            if (msg['type'] == 'location')
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.location_on,
                      size: 16, color: textColor),
                  const SizedBox(width: 6),
                  Text(
                    "Shared location",
                    style: TextStyle(color: textColor),
                  ),
                ],
              )
            else
              Text(
                msg['text'] ?? '',
                style: TextStyle(
                  color: textColor,
                  fontSize: 14,
                ),
              ),

            const SizedBox(height: 4),

            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if ((msg['likedBy'] as List?)?.isNotEmpty ??
                    false)
                  const Icon(Icons.favorite,
                      size: 12, color: Colors.red),
                const SizedBox(width: 4),
                Text(
                  _formatTime(msg['createdAt']),
                  style: TextStyle(
                    fontSize: 10,
                    color:
                    textColor.withOpacity(0.6),
                  ),
                ),
                if (isMe) ...[
                  const SizedBox(width: 6),
                  Icon(
                    (msg['seenBy'] as List?)!.length >
                        1
                        ? Icons.done_all
                        : Icons.done,
                    size: 14,
                    color: (msg['seenBy'] as List?)!.length >
                        1
                        ? scheme.secondary
                        : textColor.withOpacity(0.6),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _formatTime(dynamic ts) {
    if (ts == null) return '';
    final time = (ts as Timestamp).toDate();
    return "${time.hour}:${time.minute.toString().padLeft(2, '0')}";
  }
}
