import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  // CONTROLLERS
  final _nameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _fathersNameController = TextEditingController();
  final _aadharController = TextEditingController();

  final _formKey = GlobalKey<FormState>();

  bool _loading = true;

  File? _profileImage;
  String? _existingImageUrl;
  String? _locality;
  Position? _position;

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;

  // ============================================================
  // LOAD EXISTING PROFILE
  // ============================================================

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = _auth.currentUser;
    if (user == null) return;

    final doc = await _firestore.collection("Users").doc(user.uid).get();
    if (!doc.exists) return;

    final data = doc.data()!;
    _nameController.text = data["name"] ?? "";
    _middleNameController.text = data["middleName"] ?? "";
    _fathersNameController.text = data["fathersName"] ?? "";
    _aadharController.text = data["aadhar"] ?? "";
    _locality = data["locality"];
    _existingImageUrl = data["profileImageUrl"];

    setState(() => _loading = false);
  }

  // ============================================================
  // IMAGE PICK
  // ============================================================

  Future<void> _pickImage() async {
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _profileImage = File(picked.path));
  }

  // ============================================================
  // LOCATION UPDATE
  // ============================================================

  Future<void> _getLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      _position = pos;

      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);
      if (marks.isNotEmpty) {
        final p = marks.first;
        setState(() {
          _locality = [
            p.subLocality,
            p.locality,
            p.administrativeArea
          ].where((e) => e != null && e!.isNotEmpty).join(", ");
        });
      }
    } catch (_) {}
  }

  // ============================================================
  // UPLOAD IMAGE
  // ============================================================

  Future<String?> _uploadProfileImage(String uid) async {
    if (_profileImage == null) return _existingImageUrl; // unchanged

    final ref = _storage.ref().child(
        "profile_images/$uid/${DateTime.now().millisecondsSinceEpoch}_${p.basename(_profileImage!.path)}");

    await ref.putFile(_profileImage!);
    return await ref.getDownloadURL();
  }

  // ============================================================
  // UPDATE PROFILE
  // ============================================================

  Future<void> _updateProfile() async {
    if (!_formKey.currentState!.validate()) return;

    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _loading = true);

    try {
      final newImageUrl = await _uploadProfileImage(user.uid);

      await _firestore.collection("Users").doc(user.uid).update({
        "name": _nameController.text.trim(),
        "middleName": _middleNameController.text.trim(),
        "fathersName": _fathersNameController.text.trim(),
        "profileImageUrl": newImageUrl,
        "locality": _locality,
        "location": _position != null
            ? {"lat": _position!.latitude, "lng": _position!.longitude}
            : null,

        /// 🔥 IMPORTANT:
        /// If profile picture was changed → reset face verification
        "photo_verified": _profileImage != null ? false : true,

        "updatedAt": FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("Profile updated")));

      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      setState(() => _loading = false);
    }
  }

  // ============================================================
  // REUSABLE UI (MATCHES CREATE PROFILE UI)
  // ============================================================

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ColorScheme scheme,
    String? Function(String?)? validator,
    bool enabled = true,
  }) {
    return TextFormField(
      controller: controller,
      enabled: enabled,
      validator: validator,
      style: TextStyle(
        color: enabled ? scheme.onSurface : scheme.onSurfaceVariant,
      ),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: TextStyle(color: scheme.onSurfaceVariant),
        prefixIcon: Icon(icon, color: scheme.onSurfaceVariant),
        filled: true,
        fillColor: scheme.surfaceVariant.withOpacity(0.4),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
      backgroundColor: scheme.background,
      appBar: AppBar(
        title: const Text("Edit Profile"),
        centerTitle: true,
        backgroundColor: scheme.background,
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        child: Form(
          key: _formKey,
          child: Column(
            children: [
              // ============================
              // PROFILE PICTURE
              // ============================
              GestureDetector(
                onTap: _pickImage,
                child: CircleAvatar(
                  radius: 62,
                  backgroundImage: _profileImage != null
                      ? FileImage(_profileImage!)
                      : (_existingImageUrl != null
                      ? NetworkImage(_existingImageUrl!)
                      : null) as ImageProvider?,
                  backgroundColor: scheme.surfaceVariant.withOpacity(0.35),
                  child: (_profileImage == null && _existingImageUrl == null)
                      ? Icon(Icons.camera_alt_rounded,
                      size: 34, color: scheme.onSurfaceVariant)
                      : null,
                ),
              ),

              const SizedBox(height: 18),

              // Info Box (same style as create profile)
              Container(
                padding:
                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: scheme.surfaceVariant.withOpacity(0.20),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.blue, width: 1.6),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 22, color: scheme.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        "If you update your profile photo, your AI face verification will reset.",
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.32,
                          color: scheme.onSurfaceVariant,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    )
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // NAME
              _textField(
                controller: _nameController,
                label: "Name",
                icon: Icons.person,
                scheme: scheme,
                validator: (v) => v == null || v.isEmpty ? "Required" : null,
              ),
              const SizedBox(height: 14),

              // SURNAME
              _textField(
                controller: _middleNameController,
                label: "Surname",
                icon: Icons.badge_rounded,
                scheme: scheme,
              ),
              const SizedBox(height: 14),

              // FATHER'S NAME
              _textField(
                controller: _fathersNameController,
                label: "Father's Name",
                icon: Icons.man_4_rounded,
                scheme: scheme,
                validator: (v) => v == null || v.isEmpty ? "Required" : null,
              ),
              const SizedBox(height: 14),

              // AADHAR (DISABLED)
              _textField(
                controller: _aadharController,
                label: "Aadhar Number",
                icon: Icons.credit_card,
                scheme: scheme,
                enabled: false,
              ),
              const SizedBox(height: 22),

              // LOCALITY ROW
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Locality: ${_locality ?? "Unknown"}",
                      style: TextStyle(color: scheme.onSurfaceVariant),
                    ),
                  ),
                  ElevatedButton(
                    onPressed: _getLocation,
                    style: ElevatedButton.styleFrom(
                      elevation: 0,
                      backgroundColor: scheme.primary,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 18, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text("Update"),
                  )
                ],
              ),

              const SizedBox(height: 32),

              // UPDATE BUTTON
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _loading ? null : _updateProfile,
                  style: ElevatedButton.styleFrom(
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _loading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    "Save Changes",
                    style: TextStyle(
                        fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
