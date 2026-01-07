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

    final doc =
    await _firestore.collection("Users").doc(user.uid).get();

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
    final picked =
    await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null) return;

    setState(() => _profileImage = File(picked.path));
  }

  // ============================================================
  // LOCATION
  // ============================================================

  Future<void> _getLocation() async {
    try {
      final pos = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      _position = pos;

      final placemarks =
      await placemarkFromCoordinates(pos.latitude, pos.longitude);

      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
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
  // UPLOAD IMAGE (ONLY IF CHANGED)
  // ============================================================

  Future<String?> _uploadProfileImage(String uid) async {
    if (_profileImage == null) return _existingImageUrl;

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
      final imageUrl = await _uploadProfileImage(user.uid);

      await _firestore.collection("Users").doc(user.uid).update({
        "name": _nameController.text.trim(),
        "middleName": _middleNameController.text.trim(),
        "fathersName": _fathersNameController.text.trim(),
        "profileImageUrl": imageUrl,
        "locality": _locality,
        "location": _position != null
            ? {
          "lat": _position!.latitude,
          "lng": _position!.longitude
        }
            : null,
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
  // UI HELPERS (UNCHANGED)
  // ============================================================

  Widget _gradientForm({required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF6D0EB5), Color(0xFF4059F1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        boxShadow: const [
          BoxShadow(
            color: Colors.black26,
            blurRadius: 14,
            offset: Offset(0, 6),
          )
        ],
      ),
      child: child,
    );
  }

  InputDecoration _input(String label, IconData icon) {
    return InputDecoration(
      labelText: label,
      labelStyle: const TextStyle(color: Colors.white70),
      prefixIcon: Icon(icon, color: Colors.white70),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
    );
  }

  Widget _gradientButton({
    required String label,
    VoidCallback? onTap,
    bool loading = false,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient:
          const LinearGradient(colors: [Color(0xFF6D0EB5), Color(0xFF4059F1)]),
          borderRadius: BorderRadius.circular(14),
        ),
        child: Center(
          child: loading
              ? const CircularProgressIndicator(color: Colors.white)
              : Text(
            label,
            style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text("Edit Profile"),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: _gradientForm(
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: GestureDetector(
                    onTap: _pickImage,
                    child: CircleAvatar(
                      radius: 55,
                      backgroundImage: _profileImage != null
                          ? FileImage(_profileImage!)
                          : (_existingImageUrl != null
                          ? NetworkImage(_existingImageUrl!)
                          : null) as ImageProvider?,
                      backgroundColor: Colors.white24,
                      child: (_profileImage == null &&
                          _existingImageUrl == null)
                          ? const Icon(Icons.camera_alt,
                          size: 34, color: Colors.white)
                          : null,
                    ),
                  ),
                ),

                const SizedBox(height: 20),

                TextFormField(
                  controller: _nameController,
                  style: const TextStyle(color: Colors.white),
                  decoration: _input("Name", Icons.person),
                  validator: (v) => v == null || v.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _middleNameController,
                  style: const TextStyle(color: Colors.white),
                  decoration:
                  _input("Middle Name", Icons.person_outline),
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _fathersNameController,
                  style: const TextStyle(color: Colors.white),
                  decoration:
                  _input("Father's Name", Icons.family_restroom),
                  validator: (v) => v == null || v.isEmpty ? "Required" : null,
                ),
                const SizedBox(height: 12),

                TextFormField(
                  controller: _aadharController,
                  enabled: false, // 🔒 lock Aadhar
                  style: const TextStyle(color: Colors.white70),
                  decoration:
                  _input("Aadhar", Icons.credit_card),
                ),

                const SizedBox(height: 16),

                Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Locality: ${_locality ?? 'Unknown'}",
                        style:
                        const TextStyle(color: Colors.white70),
                      ),
                    ),
                    InkWell(
                      onTap: _getLocation,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            vertical: 8, horizontal: 16),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [
                              Color(0xFF6D0EB5),
                              Color(0xFF4059F1)
                            ],
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text("Update",
                            style: TextStyle(color: Colors.white)),
                      ),
                    )
                  ],
                ),

                const SizedBox(height: 24),

                _gradientButton(
                  label: "Update Profile",
                  onTap: _loading ? null : _updateProfile,
                  loading: _loading,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
