import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../UI/Connect/ChatScreen.dart';
import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../UI/Connect/ChatScreen.dart';
import 'dart:io';


class ClaimBottomSheet extends StatefulWidget {
  final Map<String, dynamic> item;
  final Map<String, dynamic> Lostitem;

  const ClaimBottomSheet({
    super.key,
    required this.item,
    required this.Lostitem,
  });

  @override
  State<ClaimBottomSheet> createState() => _ClaimBottomSheetState();
}

class _ClaimBottomSheetState extends State<ClaimBottomSheet> {
  final _imeiController = TextEditingController();

  File? _billImage;
  bool _uploading = false;

  /// ---------------- RULES ----------------

  bool get _isClaiming {
    return widget.item['type'] == 'found_item';
  }

  bool get _isPhoneOrExpensive {
    final text = (widget.item['summary'] ?? '').toString().toLowerCase();
    return text.contains('phone') ||
        text.contains('mobile') ||
        text.contains('iphone') ||
        text.contains('android') ||
        text.contains('gold') ||
        text.contains('jewellery') ||
        text.contains('watch') ||
        text.contains('laptop');
  }

  String get _buttonText {
    return _isClaiming ? "Claim This Item" : "Report to Owner";
  }

  /// ---------------- IMAGE PICK ----------------

  Future<void> _pickBillImage() async {
    final picker = ImagePicker();
    final img = await picker.pickImage(source: ImageSource.gallery);
    if (img != null) {
      setState(() => _billImage = File(img.path));
    }
  }

  /// ---------------- CHAT + PROOF ----------------

  Future<void> _submit(BuildContext context) async {
    // 🔒 Enforce proof ONLY when claiming
    if (_isClaiming && _isPhoneOrExpensive && _billImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Ownership proof is required")),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser!;
    final chatId =
        "${widget.Lostitem['docId']}_${widget.item['docId']}";

    final chatRef =
    FirebaseFirestore.instance.collection('chats').doc(chatId);

    if (!(await chatRef.get()).exists) {
      await chatRef.set({
        "chatId": chatId,
        "users": [user.uid, widget.item['userId']],
        "lostItemId": widget.Lostitem['docId'],
        "foundItemId": widget.item['docId'],
        "lastMessage": "",
        "lastMessageTime": FieldValue.serverTimestamp(),
        "is_active": true,
        "lastSenderId": user.uid,
      });
    }

    // 🔥 Upload bill as FIRST MESSAGE (only when claiming)
    if (_isClaiming && _billImage != null) {
      setState(() => _uploading = true);

      final ref = FirebaseStorage.instance.ref(
        "chat_proofs/$chatId/${DateTime.now().millisecondsSinceEpoch}.jpg",
      );

      final upload = await ref.putFile(_billImage!);
      final url = await upload.ref.getDownloadURL();

      await chatRef.collection('messages').add({
        "type": "image",
        "imageUrl": url,
        "text": "Ownership proof document",
        "senderId": user.uid,
        "timestamp": FieldValue.serverTimestamp(),
      });

      await chatRef.update({
        "lastMessage": "Ownership proof document",
        "lastMessageTime": FieldValue.serverTimestamp(),
      });
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => ChatScreen(chatId: chatId),
      ),
    );
  }

  /// ---------------- UI ----------------

  @override
  Widget build(BuildContext context) {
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

            /// DRAG HANDLE
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade400,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            /// IMAGES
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

            /// SUMMARY
            Text(
              widget.item['summary'] ?? '',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 20),

            /// PROOF UI — ONLY WHEN CLAIMING
            if (_isClaiming)
              !_isPhoneOrExpensive
                  ? TextField(
                controller: _imeiController,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  labelText: "IMEI Number",
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              )
                  : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickBillImage,
                    icon: const Icon(Icons.upload_file),
                    label: const Text("Upload Ownership Bill"),
                  ),
                  if (_billImage != null)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        "Bill selected ✔",
                        style: TextStyle(color: Colors.green),
                      ),
                    ),
                ],
              ),

            const SizedBox(height: 24),

            /// ACTION BUTTON
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _uploading ? null : () => _submit(context),
                child: _uploading
                    ? const CircularProgressIndicator()
                    : Text(
                  _buttonText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
