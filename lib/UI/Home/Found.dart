import 'dart:async'; // Added
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dashfindai/Utils/mapStyle.dart'; // Added
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart'; // Added
import 'package:flutter/gestures.dart'; // Added
import 'package:flutter/material.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:geocoding/geocoding.dart'; // Added
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart'; // Added

import '../../Utils/ProximityRadar.dart'; // Added

// ------------------------------------------------------------------
// DATA MODEL (Unchanged)
// ------------------------------------------------------------------
class ImageMetadata {
  final String summary;
  final List<String> keyPoints;
  final List<String> tags;
  final GeoPoint location;
  final Timestamp timestamp;
  final List<String> imageUrls;

  ImageMetadata({
    required this.summary,
    required this.keyPoints,
    required this.tags,
    required this.location,
    required this.timestamp,
    required this.imageUrls,
  });

  Map<String, dynamic> toJson() {
    return {
      'summary': summary,
      'keyPoints': keyPoints,
      'tags': tags,
      'location': location,
      'timestamp': timestamp,
      'images': imageUrls,
    };
  }
}

// ------------------------------------------------------------------
// MAIN WIDGET
// ------------------------------------------------------------------
class Found extends StatefulWidget {
  final List<File> images;

  const Found({super.key, required this.images});

  @override
  State<Found> createState() => _FoundState();
}

class _FoundState extends State<Found> {
  // STATE VARIABLES
  bool _isLoading = false;
  Map<String, dynamic>? _parsedMetadata;
  List<String> _tags = [];

  // LOCATION STATE (NEW)
  Position? _currentPosition;
  String _locationAddress = "Fetching location...";
  bool _isLocationLoading = false;

  @override
  void initState() {
    super.initState();
    Gemini.init(apiKey: 'AIzaSyAyrlvqe1yLWGQQiXROY5mMEcAI3tkqgqg', enableDebugging: true);
    // Fetch initial location on startup (NEW)
    _initializeLocation();
  }

  // ------------------------------------------------------------------
  // LOCATION LOGIC (NEW)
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

    try {
      final List<Placemark> placemarks = await placemarkFromCoordinates(lat, lng);
      final Placemark place = placemarks.isNotEmpty ? placemarks.first : Placemark();

      String area = '';
      if ((place.subLocality ?? '').isNotEmpty) {
        area = "${place.subLocality}, ${place.locality}";
      } else if ((place.locality ?? '').isNotEmpty) {
        area = place.locality!;
      } else {
        area = "Unknown Area";
      }

      setState(() {
        _currentPosition = Position(
          longitude: lng,
          latitude: lat,
          timestamp: DateTime.now(),
          accuracy: 0,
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
    } catch (e) {
      setState(() {
        _locationAddress = "Unknown Area ($lat, $lng)";
        _isLocationLoading = false;
      });
    }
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

        GoogleMapController? mapController;

        return FractionallySizedBox(
          heightFactor: 0.85,
          child: ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
            child: Stack(
              children: [
                // ================= MAP =================
                GoogleMap(
                  initialCameraPosition: CameraPosition(
                    target: tempTarget,
                    zoom: 15,
                  ),
                  myLocationEnabled: true,
                  myLocationButtonEnabled: true,
                  zoomControlsEnabled: false,
                  gestureRecognizers: {
                    Factory<OneSequenceGestureRecognizer>(
                          () => EagerGestureRecognizer(),
                    ),
                  },
                  onMapCreated: (controller) {
                    mapController = controller;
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

                // ================= CENTER PIN =================
                Center(
                  child: SizedBox(
                    width: 180,
                    height: 180,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        ProximityRadar(
                          color: scheme.primary,
                          size: 180,
                        ),
                        const Icon(
                          Icons.location_on,
                          size: 48,
                          color: Colors.red,
                        ),
                      ],
                    ),
                  ),
                ),

                // ================= DONE BUTTON =================
                Positioned(
                  bottom: 24,
                  left: 16,
                  right: 16,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDark ? scheme.primaryContainer : scheme.primary,
                      foregroundColor: isDark ? scheme.onPrimaryContainer : scheme.onPrimary,
                      elevation: isDark ? 0 : 2,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _updateLocationState(tempTarget.latitude, tempTarget.longitude);
                    },
                    child: const Text(
                      "Done",
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                  ),
                ),

                // ================= CLOSE =================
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
  // LOGIC: SINGLE BUTTON HANDLER
  // ------------------------------------------------------------------
  void _handleMainButtonPress() {
    if (_parsedMetadata == null) {
      _generateMetadata();
    } else {
      _saveToFirebase();
    }
  }

  // ------------------------------------------------------------------
  // STEP 1: GENERATE METADATA (AI) - (Unchanged)
  // ------------------------------------------------------------------
  Future<void> _generateMetadata() async {
    setState(() => _isLoading = true);

    try {
      final List<Uint8List> imageBytesList = await Future.wait(
          widget.images.map((file) => file.readAsBytes()).toList()
      );

      const prompt = '''
Analyze these images of a found item. Generate a JSON object with EXTREME detail.
Required structure:
{
  "summary": "Concise title identifying the item",
  "tags": ["array", "of", "10", "visual", "keywords"],
  "category": "Broad Category (e.g. Electronics, Keys, Accessories)",
  "color_primary": "Main color name",
  "color_secondary": "Secondary color or 'None'",
  "brand_visible": "Brand name if visible, else 'Unknown'",
  "text_detected": "Any text readable on the item",
  "material_look": "Plastic, Metal, Leather, etc.",
  "damage_check": "Visible scratches, cracks, or 'Good Condition'",
  "keyPoints": ["List", "of", "specific", "distinctive", "details"]
}
Return only valid JSON.
''';

      final response = await Gemini.instance.textAndImage(
        text: prompt,
        images: imageBytesList,
        modelName: 'gemini-1.5-flash',
      );

      final String? raw = response?.output;
      if (raw == null || raw.isEmpty) throw Exception('Empty response from AI');

      final int start = raw.indexOf('{');
      final int end = raw.lastIndexOf('}');
      final String jsonString = (start != -1 && end != -1)
          ? raw.substring(start, end + 1)
          : raw;

      final Map<String, dynamic> parsed = json.decode(jsonString);

      setState(() {
        _parsedMetadata = parsed;
        _tags = (parsed['tags'] is List)
            ? List<String>.from(parsed['tags'])
            : [];
        _isLoading = false;
      });

    } catch (e) {
      _showSnackBar('Analysis Failed: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  // ------------------------------------------------------------------
  // STEP 2: UPLOAD IMAGES & SAVE TO FIRESTORE (UPDATED)
  // ------------------------------------------------------------------
  Future<void> _saveToFirebase() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showSnackBar('You must be logged in.', isError: true);
      return;
    }

    // Ensure location exists
    if (_currentPosition == null) {
      _showSnackBar('Please verify the location first.', isError: true);
      return;
    }

    setState(() => _isLoading = true);

    try {
      final geoPoint = GeoPoint(
        _currentPosition!.latitude,
        _currentPosition!.longitude,
      );

      final docRef = FirebaseFirestore.instance.collection('all_items').doc();

      // --------------------------
      // STEP 1 — Upload All Images
      // --------------------------
      List<String> imageUrls = [];
      try {
        final uploadTasks = widget.images.map((file) async {
          final String fileName =
              '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';

          final Reference ref = FirebaseStorage.instance
              .ref()
              .child('found_items_images')
              .child(docRef.id)
              .child(fileName);

          await ref.putFile(file);
          return await ref.getDownloadURL();
        }).toList();

        imageUrls = await Future.wait(uploadTasks);
      } catch (e) {
        throw Exception("Image upload failed: $e");
      }

      // --------------------------
      // Extract Parsed Metadata
      // --------------------------
      final String summary =
          (_parsedMetadata?['summary'] as String?) ?? 'Found Item';

      final List<String> tags = (_parsedMetadata?['tags'] is List)
          ? List<String>.from(_parsedMetadata!['tags'])
          : [];

      final List<String> keyPoints = (_parsedMetadata?['keyPoints'] is List)
          ? List<String>.from(_parsedMetadata!['keyPoints'])
          : [];

      // -------------------------------------------------------
      // STEP 2 — Deactivate ALL previous items of this user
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
      // STEP 3 — Create the new FOUND item with is_active = TRUE
      // -------------------------------------------------------
      await docRef.set({
        'docId': docRef.id,
        'userId': user.uid,
        'type': 'found_item',
        'summary': summary,
        'tags': tags,
        'key_points': keyPoints.join(''),
        'location': geoPoint,
        'location_address': _locationAddress,
        'is_active': true,
        'timestamp': Timestamp.now(),
        'images': imageUrls,
      });

      _showSnackBar('Item Listed Successfully!');

      if (mounted) Navigator.pop(context);

    } catch (e) {
      _showSnackBar('Save Error: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<Position> _getCurrentLocation() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) throw Exception('Location services disabled.');
    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) throw Exception('Location denied.');
    }
    if (permission == LocationPermission.deniedForever) throw Exception('Location permanently denied.');
    return await Geolocator.getCurrentPosition();
  }

  void _showSnackBar(String message, {bool isError = false}) {
    if (!mounted) return;
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message, style: TextStyle(color: isError ? colorScheme.onError : colorScheme.onPrimary)),
      backgroundColor: isError ? colorScheme.error : Colors.green.shade700,
    ));
  }

  // ------------------------------------------------------------------
  // UI BUILD
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final textTheme = theme.textTheme;

    final bool isStepTwo = _parsedMetadata != null;

    String buttonText = "1. Analyze Images";
    Color buttonColor = colorScheme.primary;
    Color buttonFgColor = colorScheme.onPrimary;
    IconData buttonIcon = Icons.auto_awesome;

    if (isStepTwo) {
      buttonText = "2. List Found Item";
      buttonColor = Colors.green.shade700;
      buttonFgColor = Colors.white;
      buttonIcon = Icons.check_circle;
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Found Item Details',
            style: textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)
        ),
        elevation: 0.5,
      ),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[

                // IMAGE PREVIEW
                SizedBox(
                  height: 200,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: widget.images.length,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: Image.file(widget.images[index], height: 200, width: 200, fit: BoxFit.cover),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 24),

                // ------------------------------------------------------------------
                // NEW: LOCATION WIDGET & NOTE
                // ------------------------------------------------------------------

                // Note Text
                Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: colorScheme.secondary),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        "Where did you find this item? Precise location helps return it.",
                        style: TextStyle(fontSize: 12, color: colorScheme.secondary, fontStyle: FontStyle.italic),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),

                // Location Card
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
                            const Text("Found Location",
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

                const SizedBox(height: 24),

                // AI RESULT PREVIEW (Visible only after Step 1)
                if (isStepTwo) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withOpacity(0.4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.outlineVariant),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(children: [
                          Icon(Icons.analytics, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Text("AI Analysis Complete",
                              style: TextStyle(fontWeight: FontWeight.bold, color: colorScheme.primary)
                          ),
                        ]),
                        Divider(color: colorScheme.outlineVariant),
                        Text(
                            _parsedMetadata!['summary'] ?? '',
                            style: textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          children: _tags.map((t) => Chip(
                            label: Text(t, style: textTheme.labelSmall),
                            backgroundColor: colorScheme.surface,
                            side: BorderSide(color: colorScheme.outline.withOpacity(0.2)),
                            materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          )).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // MAIN ACTION BUTTON
                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleMainButtonPress,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: buttonFgColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                    ),
                    child: _isLoading
                        ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(width: 20, height: 20, child: CircularProgressIndicator(
                            color: buttonFgColor,
                            strokeWidth: 2
                        )),
                        const SizedBox(width: 12),
                        const Text("Processing...", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    )
                        : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(buttonIcon),
                        const SizedBox(width: 10),
                        Text(buttonText, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                      ],
                    ),
                  ),
                ),

                if (isStepTwo)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Text(
                      "Review the details above before saving.",
                      textAlign: TextAlign.center,
                      style: textTheme.bodySmall?.copyWith(color: colorScheme.onSurfaceVariant),
                    ),
                  ),
              ],
            ),
          ),

          // Full screen loading overlay
          if (_isLoading)
            Container(color: colorScheme.surface.withOpacity(0.5)),
        ],
      ),
    );
  }
}