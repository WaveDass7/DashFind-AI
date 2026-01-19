import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dashfindai/Utils/mapStyle.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../Utils/ProximityRadar.dart';

// ------------------------------------------------------------------
// MAIN WIDGET
// ------------------------------------------------------------------
class MetadataGeneratorWidgetPrompt extends StatefulWidget {
  const MetadataGeneratorWidgetPrompt({super.key});

  @override
  State<MetadataGeneratorWidgetPrompt> createState() => _MetadataGeneratorWidgetPromptState();
}

class _MetadataGeneratorWidgetPromptState extends State<MetadataGeneratorWidgetPrompt> {
  final TextEditingController _descriptionController = TextEditingController();

  bool _isLoading = false;
  Map<String, dynamic>? _pendingMetadata;

  // LOCATION STATE
  Position? _currentPosition;
  String _locationAddress = "Fetching location...";
  bool _isLocationLoading = false;

  @override
  void initState() {
    super.initState();
    Gemini.init(apiKey: 'AIzaSyAyrlvqe1yLWGQQiXROY5mMEcAI3tkqgqg', enableDebugging: true);
    _initializeLocation();
  }

  // ------------------------------------------------------------------
  // LOCATION LOGIC (Standardized)
  // ------------------------------------------------------------------

  Future<void> _initializeLocation() async {
    setState(() => _isLocationLoading = true);
    try {
      Position pos = await _getCurrentLocation();
      await _updateLocationState(pos.latitude, pos.longitude);
    } catch (e) {
      setState(() {
        _locationAddress = "Location not found. Tap to select.";
        _isLocationLoading = false;
      });
    }
  }
  Future<void> _updateLocationState(double lat, double lng) async {
    setState(() => _isLocationLoading = true);

    String area = "Unknown Area";

    try {
      final placemarks = await placemarkFromCoordinates(lat, lng);
      if (placemarks.isNotEmpty) {
        final p = placemarks.first;
        if ((p.subLocality ?? "").isNotEmpty) {
          area = "${p.subLocality}, ${p.locality}";
        } else if ((p.locality ?? "").isNotEmpty) {
          area = p.locality!;
        }
      }
    } catch (_) {
      area = "Unknown Area ($lat, $lng)";
    }

    setState(() {
      _currentPosition = Position(
        latitude: lat,
        longitude: lng,
        timestamp: DateTime.now(),
        accuracy: 10,
        altitude: 0,
        altitudeAccuracy: 0,
        heading: 0,
        headingAccuracy: 0,
        speed: 0,
        speedAccuracy: 0,
      );
      _locationAddress = area;
      _isLocationLoading = false;
    });
  }


  void _openLocationPicker() {
    if (_currentPosition == null) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final bool isDark = Theme.of(context).brightness == Brightness.dark;
        final scheme = Theme.of(context).colorScheme;

        LatLng tempTarget = LatLng(
          _currentPosition!.latitude,
          _currentPosition!.longitude,
        );

        return FractionallySizedBox(
          heightFactor: 0.85,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: tempTarget,
                    zoom: 15,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  zoomControlsEnabled: false,
                  gestureRecognizers: {
                    Factory<OneSequenceGestureRecognizer>(() => EagerGestureRecognizer()),
                  },
                  onMapCreated: (controller) {
                    if (isDark) {
                      controller.setMapStyle(MapStyles.dark);
                    } else {
                      controller.setMapStyle(null);
                    }
                  },
                  onCameraMove: (position) {
                    tempTarget = position.target;
                  },
                ),
                Center(
                  child: SizedBox(
                    width: 180,
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ProximityRadar(color: scheme.primary, size: 180),
                        const Icon(Icons.location_on, size: 48, color: Colors.red),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? scheme.primaryContainer : scheme.primary,
                      foregroundColor: isDark ? scheme.onPrimaryContainer : scheme.onPrimary,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _updateLocationState(tempTarget.latitude, tempTarget.longitude);
                    },
                    child: const Text("Done", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  child: CircleAvatar(
                    backgroundColor: Colors.white,
                    child: IconButton(
                      icon: const Icon(Icons.close, color: Colors.black),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ------------------------------------------------------------------
  // GEMINI ANALYSIS & UI
  // ------------------------------------------------------------------
  Future<void> _generateMetadata() async {
    if (_descriptionController.text.trim().isEmpty) return;
    setState(() => _isLoading = true);

    try {
      // PROMPT UPDATED: To match the exact structure of "ListLostItem"
      final prompt = '''
You are an AI trained to identify lost items using global internet knowledge
about brands, models, materials, technology, fashion, and product history.

Analyze the following item description:

"${_descriptionController.text}"

Return ONLY JSON with the following structure:

{
  "summary": "Short clear title",
  "tags": ["10 strong internet-aware keywords"],
  "category": "General item category (Electronics, Wallet, Keys, Fashion, Jewelry, Bags, Personal Items, etc.)",
  "brand_visible": "Try to infer brand using world knowledge. If unknown, guess possible brands based on description.",
  "model_guess": "Possible model name if item resembles a common product.",
  "color_primary": "Main color",
  "color_secondary": "Secondary color if mentioned",
  "material_look": "Common real-world materials for this item based on description (Metal, Plastic, Leather, Fabric)",
  "estimated_value": "Realistic price estimate based on brand and type",
  "damage_check": "Mentioned damage or 'Good Condition'",
  "text_detected": "Any words, names, printed labels in the description",
  "keyPoints": [
     "3 to 6 unique identifiers that help match the lost item"
  ]
}

Rules:
- Use internet knowledge about brands & products.
- If unsure, use best realistic guess.
- Return only valid JSON.
''';

      final response = await Gemini.instance.text(prompt);
      final raw = response?.output ?? "";

      final int start = raw.indexOf('{');
      final int end = raw.lastIndexOf('}');
      final String jsonString = (start != -1 && end != -1)
          ? raw.substring(start, end + 1)
          : raw;

      setState(() {
        _pendingMetadata = json.decode(jsonString);
        _isLoading = false;
      });
    } catch (e) {
      setState(() => _isLoading = false);
      _showSnackBar("Error analyzing text: $e", isError: true);
    }
  }

  Future<void> _saveToFirebase() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showSnackBar('You must be logged in.', isError: true);
      return;
    }

    if (_currentPosition == null) {
      _showSnackBar('Please verify the location first.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final docRef =
      FirebaseFirestore.instance.collection('all_items').doc();

      final geoPoint = GeoPoint(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      final String summary =
          (_pendingMetadata?['summary'] as String?) ?? 'Lost Item';

      final List<String> tags = (_pendingMetadata?['tags'] is List)
          ? List<String>.from(_pendingMetadata!['tags'])
          : [];

      final List<String> keyPoints = (_pendingMetadata?['keyPoints'] is List)
          ? List<String>.from(_pendingMetadata!['keyPoints'])
          : [];

      // -------------------------------------------------------
      // STEP 1 — Deactivate every existing item of this user
      // -------------------------------------------------------
      final QuerySnapshot existingItems = await FirebaseFirestore.instance
          .collection('all_items')
          .where('userId', isEqualTo: user.uid)
          .get();

      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (var doc in existingItems.docs) {
        batch.update(doc.reference, {'is_active': false});
      }

      await batch.commit();

      // -------------------------------------------------------
      // STEP 2 — Add NEW PROMPT-BASED LOST ITEM as active
      // -------------------------------------------------------
      await docRef.set({
        'docId': docRef.id,
        'userId': user.uid,
        'type': 'lost_item_prompt',
        'summary': summary,
        'tags': tags,
        'key_points': keyPoints.join(''),
        'location': geoPoint,
        'location_address': _locationAddress,
        'is_active': true,
        'timestamp': Timestamp.now(),
        'images': null,       // Explicitly null for text-only item
      });

      _showSnackBar('Item Listed Successfully!');

      setState(() {
        _descriptionController.clear();
        _pendingMetadata = null;
        _isLoading = false;
      });

    } catch (e) {
      _showSnackBar('Save Error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      await Geolocator.openLocationSettings();
      throw Exception('Location services disabled.');
    }

    LocationPermission permission = await Geolocator.checkPermission();

    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        throw Exception('Location denied.');
      }
    }

    if (permission == LocationPermission.deniedForever) {
      await Geolocator.openAppSettings();
      throw Exception('Location permanently denied.');
    }

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.best,
    );
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? Colors.red : Colors.green,
    ));
  }

  // ------------------------------------------------------------------
  // UI BUILD
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    return Scaffold(
      backgroundColor: colorScheme.surface,
      appBar: AppBar(
        title: Text("Describe Your Item",
            style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.bold)
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            // 1. TEXT INPUT
            Container(
              decoration: BoxDecoration(
                color: colorScheme.surfaceVariant.withOpacity(0.3),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: colorScheme.outlineVariant),
              ),
              child: TextField(
                controller: _descriptionController,
                maxLines: 6,
                style: const TextStyle(fontSize: 17),
                decoration: const InputDecoration(
                  hintText: "Type a detailed description here (e.g. 'Red Nike backpack with a broken zipper lost near Central Park')...",
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.all(20),
                ),
                onChanged: (_) {
                  if (_pendingMetadata != null) setState(() => _pendingMetadata = null);
                },
              ),
            ),

            const SizedBox(height: 24),

            // 2. LOCATION CARD (Standardized)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                  color: colorScheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: colorScheme.outlineVariant),
                  boxShadow: [
                    BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 4, offset: const Offset(0, 2))
                  ]
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                        color: Colors.orange.shade100,
                        shape: BoxShape.circle
                    ),
                    child: Icon(Icons.location_on, color: Colors.orange.shade800),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text("Location",
                            style: TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey)
                        ),
                        const SizedBox(height: 4),
                        _isLocationLoading
                            ? const SizedBox(height: 15, width: 15, child: CircularProgressIndicator(strokeWidth: 2))
                            : Text(
                          _locationAddress,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                  TextButton(
                      onPressed: _openLocationPicker,
                      child: const Text("Change")
                  )
                ],
              ),
            ),

            const SizedBox(height: 25),

            // 3. ANALYSIS RESULT
            if (_pendingMetadata != null) _buildPreviewCard(colorScheme),
            const SizedBox(height: 30),

            // 4. ACTION BUTTON
            SizedBox(
              width: double.infinity,
              height: 60,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _pendingMetadata == null
                      ? colorScheme.primary               // theme primary
                      : colorScheme.tertiaryContainer,     // theme accent for success
                  foregroundColor: colorScheme.onPrimary,   // dynamic text/icon contrast
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                ),
                onPressed: _isLoading
                    ? null
                    : (_pendingMetadata == null ? _generateMetadata : _saveToFirebase),
                child: _isLoading
                    ? CircularProgressIndicator(
                  color: colorScheme.onPrimary,
                )
                    : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      _pendingMetadata == null ? Icons.auto_awesome : Icons.check_circle,
                      color: colorScheme.onPrimary,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      _pendingMetadata == null ? "Analyze Text" : "Save Listing",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: colorScheme.onPrimary,   // theme text color
                      ),
                    ),
                  ],
                ),
              )
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewCard(ColorScheme scheme) {
    final tags = (_pendingMetadata!['tags'] as List).take(5).toList();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.primaryContainer.withOpacity(0.3),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            Icon(Icons.analytics, color: scheme.primary),
            const SizedBox(width: 8),
            Text("AI Analysis", style: TextStyle(fontWeight: FontWeight.bold, color: scheme.primary)),
          ]),
          const Divider(),
          Text(_pendingMetadata!['summary'] ?? "Item", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 10),
          _row(Icons.label_outline, "Category", _pendingMetadata!['category'] ?? "Unknown"),
          _row(Icons.palette_outlined, "Color", _pendingMetadata!['color_primary'] ?? "Unknown"),
          _row(Icons.branding_watermark, "Brand", _pendingMetadata!['brand_visible'] ?? "Unknown"),

          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: tags.map((t) => Chip(
              label: Text(t, style: const TextStyle(fontSize: 12)),
              backgroundColor: scheme.surface,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            )).toList(),
          )
        ],
      ),
    );
  }

  Widget _row(IconData icon, String title, String val) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 10),
          Text("$title: ", style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
          Expanded(child: Text(val, style: const TextStyle(fontSize: 14))),
        ],
      ),
    );
  }
}