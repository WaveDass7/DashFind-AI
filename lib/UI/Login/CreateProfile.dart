import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;

import 'VerifyFaceWithAI.dart';

class ProfileInfoScreen extends StatefulWidget {
  const ProfileInfoScreen({super.key});

  @override
  State<ProfileInfoScreen> createState() => _ProfileInfoScreenState();
}

class _ProfileInfoScreenState extends State<ProfileInfoScreen> {
  // PROFILE CONTROLLERS
  final _nameController = TextEditingController();
  final _middleNameController = TextEditingController();
  final _fathersNameController = TextEditingController();
  final _aadharController = TextEditingController();
  DateTime? _dob;


  final _formKeyProfile = GlobalKey<FormState>();

  bool _isLoading = false;

  File? _profileImage;
  String? _locality;
  Position? _position;

  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  final _storage = FirebaseStorage.instance;


  @override
  void initState() {
    _handlePermission();
    super.initState();
  } // ============================================================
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
  Future<bool> _handlePermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    // Check if location services are enabled
    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enable Location Services")),
      );
      return false;
    }

    // Check permission
    permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Location Permission Denied")),
        );
        return false;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text("Location permission permanently denied. Enable from settings.")),
      );
      await Geolocator.openAppSettings();
      return false;
    }

    return true;
  }


  Future<void> _getLocation() async {
    try {
      final hasPermission = await _handlePermission();
      if (!hasPermission) return;

      final pos = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      _position = pos;

      final marks = await placemarkFromCoordinates(pos.latitude, pos.longitude);

      if (marks.isNotEmpty) {
        final p = marks.first;
        setState(() {
          _locality = [
            p.subLocality,
            p.locality,
            p.administrativeArea,
          ]
              .where((e) => e != null && e!.isNotEmpty)
              .join(", ");
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Location Error: $e")));
    }
  }


  // ============================================================
  // UPLOAD IMAGE
  // ============================================================

  Future<String?> _uploadProfileImage(String uid) async {
    if (_profileImage == null) return null;

    final ref = _storage
        .ref()
        .child("profile_images/$uid/${DateTime.now().millisecondsSinceEpoch}_${p.basename(_profileImage!.path)}");

    await ref.putFile(_profileImage!);
    return await ref.getDownloadURL();
  }

  // ============================================================
  // SAVE PROFILE
  // ============================================================

  Future<void> _saveProfile() async {
    // Validate text fields
    if (!_formKeyProfile.currentState!.validate()) return;

    // Check DOB
    if (_dob == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please select Date of Birth")),
      );
      return;
    }

    // Check Profile Picture
    if (_profileImage == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please upload a profile picture")),
      );
      return;
    }

    final user = _auth.currentUser;
    if (user == null) return;

    setState(() => _isLoading = true);

    try {
      // Get location
      await _getLocation();

      // Upload image
      final imageUrl = await _uploadProfileImage(user.uid);

      // Save to Firestore
      await _firestore.collection("Users").doc(user.uid).set({
        "uid": user.uid,
        "email": user.email,
        "name": _nameController.text.trim(),
        "middleName": _middleNameController.text.trim(),
        "fathersName": _fathersNameController.text.trim(),
        "aadhar": _aadharController.text.trim(),
        "profileImageUrl": imageUrl,
        "locality": _locality,
        "aadhar_verified": false,
        "photo_verified": false,
        "good_karma": 0,
        "location": _position != null
            ? {
          "lat": _position!.latitude,
          "lng": _position!.longitude,
        }
            : null,
        "dob": _dob?.toIso8601String(),
        "createdAt": FieldValue.serverTimestamp(),
      });

      // Navigate to VerifyFaceWithAI
      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => VerifyFaceWithAI(networkImageUrl: imageUrl!,),
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ============================================================
  // UI HELPERS (UNCHANGED)
  // ============================================================

  Widget _textField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    required ColorScheme scheme,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      validator: validator,
      style: TextStyle(color: scheme.onSurface),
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
  // BUILD (UNCHANGED LOOK)
  // ============================================================
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final user = _auth.currentUser;

    return Scaffold(
      backgroundColor: scheme.background,
      appBar: AppBar(
        title: const Text("Create Profile"),
        centerTitle: true,
        elevation: 0,
        backgroundColor: scheme.background,
      ),

      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        child: Form(
          key: _formKeyProfile,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// UID TEXT


            //  const SizedBox(height: 20),

              /// ----------------------------------------
              /// PROFILE PHOTO SECTION
              /// ----------------------------------------
              Center(
                child: Column(
                  children: [
                    GestureDetector(
                      onTap: _pickImage,
                      child: CircleAvatar(
                        radius: 62,
                        backgroundImage:
                        _profileImage != null ? FileImage(_profileImage!) : null,
                        backgroundColor: scheme.surfaceVariant.withOpacity(0.35),
                        child: _profileImage == null
                            ? Icon(
                          Icons.camera_alt_rounded,
                          size: 34,
                          color: scheme.onSurfaceVariant,
                        )
                            : null,
                      ),
                    ),

                    const SizedBox(height: 12),

                    /// AI Verification NOTE
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: scheme.surfaceVariant.withOpacity(0.20),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color: Colors.blue, // Blue border
                          width: 1.6,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.error_outline_rounded,
                            color: scheme.primary,
                            size: 22,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              "Upload a clear selfie.\nYour face will be verified using AI for ensuring authenticity and enhancing trust within our community.",
                              style: TextStyle(
                                fontSize: 13.5,
                                height: 1.32,
                                color: scheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )



                  ],
                ),
              ),

              const SizedBox(height: 28),

              /// ----------------------------------------
              /// NAME
              /// ----------------------------------------
              _textField(
                controller: _nameController,
                label: "Name",
                icon: Icons.person,
                scheme: scheme,
                validator: (v) => v == null || v.isEmpty ? "Required" : null,
              ),

              const SizedBox(height: 14),

              /// FATHER'S NAME
              _textField(
                controller: _fathersNameController,
                label: "Father's Name",
                icon: Icons.man_3_rounded,
                scheme: scheme,
                validator: (v) => v == null || v.isEmpty ? "Required" : null,
              ),

              const SizedBox(height: 14),

              /// SURNAME
              _textField(
                controller: _middleNameController,
                label: "Surname",
                icon: Icons.badge_rounded,
                scheme: scheme,
              ),

              const SizedBox(height: 18),

              /// ----------------------------------------
              /// DOB PICKER
              /// ----------------------------------------
              GestureDetector(
                onTap: () async {
                  final picked = await showDatePicker(
                    context: context,
                    firstDate: DateTime(1940),
                    lastDate: DateTime.now(),
                    initialDate: DateTime(2000),
                  );
                  if (picked != null) {
                    setState(() => _dob = picked);
                  }
                },
                child: Container(
                  padding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
                  decoration: BoxDecoration(
                    color: scheme.surfaceVariant.withOpacity(0.4),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.calendar_month_rounded,
                          color: scheme.onSurfaceVariant),
                      const SizedBox(width: 12),
                      Text(
                        _dob == null
                            ? "Select Date of Birth"
                            : "${_dob!.day}/${_dob!.month}/${_dob!.year}",
                        style:
                        TextStyle(color: scheme.onSurface, fontSize: 15),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 24),

              /// ----------------------------------------
              /// LOCALITY
              /// ----------------------------------------
              Row(
                children: [
                  Expanded(
                    child: Text(
                      "Locality: ${_locality ?? 'Unknown'}",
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
                          borderRadius: BorderRadius.circular(12)),
                    ),
                    child: const Text("Get"),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              /// ----------------------------------------
              /// SAVE BUTTON
              /// ----------------------------------------
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    elevation: 1,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: _isLoading
                      ? const CircularProgressIndicator(color: Colors.white)
                      : const Text(
                    "Save Profile",
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}