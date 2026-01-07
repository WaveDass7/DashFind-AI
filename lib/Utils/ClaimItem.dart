import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../UI/Connect/ChatScreen.dart';

class ClaimBottomSheet extends StatefulWidget {
  final Map<String, dynamic> item;
  final Map<String, dynamic> Lostitem;
  const ClaimBottomSheet({super.key, required this.item,required this.Lostitem});

  @override
  State<ClaimBottomSheet> createState() => _ClaimBottomSheetState();
}

class _ClaimBottomSheetState extends State<ClaimBottomSheet> {
  final _imeiController = TextEditingController();
  bool _imeiError = false;
  bool _loadingGemini = true;
  String? _geminiResult;

  bool get _isPhone {
    final summary = (widget.item['summary'] ?? '').toString().toLowerCase();
    return summary.contains('phone') ||
        summary.contains('mobile') ||
        summary.contains('iphone') ||
        summary.contains('android');
  }

  @override
  void initState() {
    super.initState();
    _callGemini();
  }

  Future<void> openClaimChat({
    required BuildContext context,
    required String foundItemId,
    required String foundUserId,
    required String lostItemId,
  }) async {
    final currentUser = FirebaseAuth.instance.currentUser!;
    final chatId = "${lostItemId}_$foundItemId";

    final chatRef =
    FirebaseFirestore.instance.collection('chats').doc(chatId);

    final snap = await chatRef.get();

    if (!snap.exists) {
      await chatRef.set({
        "chatId": chatId,
        "users": [currentUser.uid, foundUserId],
        "lostItemId": lostItemId,
        "foundItemId": foundItemId,
        "lastMessage": "",
        "lastMessageTime": FieldValue.serverTimestamp(),
        "lastSenderId": "",
        "unread": {
          currentUser.uid: 0,
          foundUserId: 0,
        }
      });
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(chatId: chatId),
      ),
    );
  }


  Future<void> _callGemini() async {
    try {
      // 🔥 Replace this with your real Gemini Cloud Function / API
      await Future.delayed(const Duration(seconds: 2));

      setState(() {
        _geminiResult =
        "AI analysis suggests a high probability this item matches your lost item.";
        _loadingGemini = false;
      });
    } catch (e) {
      setState(() {
        _geminiResult = "AI verification failed.";
        _loadingGemini = false;
      });
    }
  }

  void _onClaim() {
    if (_isPhone && _imeiController.text.trim().isEmpty) {
      setState(() => _imeiError = true);
      return;
    }

    Navigator.pop(context);

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("Claim request sent")),
    );

    // 🔥 Firestore / Cloud Function call goes here
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final images = widget.item['images'] as List? ?? [];

    return Padding(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- Drag Handle ---
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: scheme.outline.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            // --- Images ---
            if (images.isNotEmpty)
              SizedBox(
                height: 90,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  itemCount: images.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) => ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: images[i],
                      width: 90,
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              ),

            const SizedBox(height: 16),

            // --- Summary ---
            Text(
              widget.item['summary'] ?? 'No summary',
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600),
            ),

            const SizedBox(height: 12),

            // --- Gemini Result ---
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.surfaceVariant,
                borderRadius: BorderRadius.circular(12),
              ),
              child: _loadingGemini
                  ? const Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                  SizedBox(width: 10),
                  Text("AI verifying match…"),
                ],
              )
                  : Text(
                _geminiResult ?? '',
                style: TextStyle(color: scheme.onSurfaceVariant),
              ),
            ),

            const SizedBox(height: 16),

            // --- IMEI (Only for Phones) ---
            if (_isPhone)
              TextField(
                controller: _imeiController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "IMEI Number",
                  errorText: _imeiError ? "IMEI is required" : null,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onChanged: (_) => setState(() => _imeiError = false),
              ),

            const SizedBox(height: 20),

            // --- Claim Button ---
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (){
                    openClaimChat(context: context, foundItemId: widget.item['docId'] , foundUserId: widget.item['userId'], lostItemId: widget.Lostitem['docId'] );
                  },
                style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: const Text(
                  "Claim This Item",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
