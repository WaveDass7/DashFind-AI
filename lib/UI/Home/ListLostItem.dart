import 'dart:async';
import 'dart:io';
import 'dart:convert';
import 'dart:typed_data';
import 'package:dashfindai/Utils/mapStyle.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_gemini/flutter_gemini.dart';
import 'package:geolocator/geolocator.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
// NEW IMPORTS
import 'package:geocoding/geocoding.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

import '../../Utils/ProximityRadar.dart';


// ------------------------------------------------------------------
// DATA MODEL (Unchanged)
// ------------------------------------------------------------------
class ImageMetadata {
  final String summary;
  final List<String> tags;
  final Map<String, dynamic> richData;
  final GeoPoint location;
  final Timestamp timestamp;

  ImageMetadata({
    required this.summary,
    required this.tags,
    required this.richData,
    required this.location,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() {
    return {
      'summary': summary,
      'tags': tags,
      'richData': richData,
      'location': location,
      'timestamp': timestamp,
    };
  }
}

// ------------------------------------------------------------------
// MAIN WIDGET
// ------------------------------------------------------------------
class ListLostItem extends StatefulWidget {
  const ListLostItem({super.key});

  @override
  State<ListLostItem> createState() => _ListLostItemState();
}

class _ListLostItemState extends State<ListLostItem> {
  final ImagePicker _picker = ImagePicker();

  // STATE VARIABLES
  List<File> _pickedImages = [];
  bool _isLoading = false;
  Map<String, dynamic>? _pendingMetadata;

  // LOCATION STATE
  Position? _currentPosition;
  String _locationAddress = "Fetching location...";
  bool _isLocationLoading = false;

  @override
  void initState() {
    Gemini.init(apiKey: 'AIzaSyAyrlvqe1yLWGQQiXROY5mMEcAI3tkqgqg', enableDebugging: true);
    super.initState();
    // Fetch initial location on startup
    _initializeLocation();
  }

  // ------------------------------------------------------------------
  // LOCATION LOGIC (New & Updated)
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

  // Helper to reverse geocode (Coords -> Address) and update state
  Future<void> _updateLocationState(double lat, double lng) async {
    setState(() => _isLocationLoading = true);

    try {
      final List<Placemark> placemarks =
      await placemarkFromCoordinates(lat, lng);

      final Placemark place = placemarks.isNotEmpty
          ? placemarks.first
          : Placemark();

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

  // Opens the Bottom Sheet Map

  void _openLocationPicker() {
    if (_currentPosition == null) return;
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (context) {
        final bool isDark =
            Theme.of(context).brightness == Brightness.dark;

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

                    // 🌙 Apply dark style only in dark mode
                    if (isDark) {
                      controller.setMapStyle(MapStyles.dark);
                    } else {
                      controller.setMapStyle(null); // default light map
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
                      backgroundColor: isDark
                          ? scheme.primaryContainer
                          : scheme.primary,
                      foregroundColor: isDark
                          ? scheme.onPrimaryContainer
                          : scheme.onPrimary,
                      elevation: isDark ? 0 : 2,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: () {
                      Navigator.pop(context);
                      _updateLocationState(
                        tempTarget.latitude,
                        tempTarget.longitude,
                      );
                    },
                    child: const Text(
                      "Done",
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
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
                      icon:
                      const Icon(Icons.close, color: Colors.black),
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
  // IMAGE LOGIC (Unchanged)
  // ------------------------------------------------------------------

  Future<void> _pickImages() async {
    try {
      final List<XFile> selectedImages = await _picker.pickMultiImage();
      if (selectedImages.isNotEmpty) {
        setState(() {
          _pickedImages = selectedImages.map((xfile) => File(xfile.path)).toList();
          _pendingMetadata = null;
        });
      }
    } catch (e) {
      _showSnackBar('Image picking failed: $e', isError: true);
    }
  }

  void _handleMainButtonPress() {
    if (_pickedImages.isEmpty) {
      _showSnackBar('Please pick an image first.', isError: true);
      return;
    }
    if (_pendingMetadata == null) {
      _generateMetadata();
    } else {
      _saveMetadata();
    }
  }

  Future<void> _generateMetadata() async {
    setState(() => _isLoading = true);
    try {
      final List<Uint8List> imageBytesList = await Future.wait(
          _pickedImages.map((file) => file.readAsBytes()).toList()
      );

      const prompt = '''
Analyze these images of a lost item. Generate a JSON object with EXTREME detail.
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
  "keyPoints": ["List", "of", "3", "to", "5", "distinctive", "features", "for", "identification"]
}
Return only valid JSON.
''';

      final response = await Gemini.instance.textAndImage(
        text: prompt,
        images: imageBytesList,
        modelName: 'gemini-1.5-flash',
      );

      final String? raw = response?.output;
      if (raw == null || raw.isEmpty) throw Exception('No response from AI');

      final int start = raw.indexOf('{');
      final int end = raw.lastIndexOf('}');
      final String jsonString = (start != -1 && end != -1 && end > start)
          ? raw.substring(start, end + 1)
          : raw;

      final Map<String, dynamic> parsed = json.decode(jsonString);

      setState(() {
        _pendingMetadata = parsed;
        _isLoading = false;
      });
    } catch (e) {
      _showSnackBar('Analysis failed: $e', isError: true);
      setState(() => _isLoading = false);
    }
  }

  Future<void> _saveMetadata() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      _showSnackBar('You must be logged in.', isError: true);
      return;
    }

    // Validation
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

      /// Create new document reference early
      final docRef = FirebaseFirestore.instance.collection('all_items').doc();

      // --------------------------
      // STEP 1 → Upload All Images
      // --------------------------
      List<String> imageUrls = [];
      try {
        final uploadTasks = _pickedImages.map((file) async {
          final String fileName =
              '${DateTime.now().millisecondsSinceEpoch}_${file.path.split('/').last}';

          final Reference ref = FirebaseStorage.instance
              .ref()
              .child('lost_items_images')
              .child(docRef.id)
              .child(fileName);

          await ref.putFile(file);
          return await ref.getDownloadURL();
        }).toList();

        imageUrls = await Future.wait(uploadTasks);
      } catch (e) {
        throw Exception('Image upload failed: $e');
      }

      // Extract metadata
      final String summary =
          (_pendingMetadata?['summary'] as String?) ?? 'Found Item';

      final List<String> tags = (_pendingMetadata?['tags'] is List)
          ? List<String>.from(_pendingMetadata!['tags'])
          : [];

      final List<String> keyPoints = (_pendingMetadata?['keyPoints'] is List)
          ? List<String>.from(_pendingMetadata!['keyPoints'])
          : [];

      // -----------------------------------
      // STEP 2 → Set all existing items inactive
      // -----------------------------------
      final QuerySnapshot existingItems = await FirebaseFirestore.instance
          .collection('all_items')
          .where('userId', isEqualTo: user.uid)
          .get();

      WriteBatch batch = FirebaseFirestore.instance.batch();

      for (var doc in existingItems.docs) {
        batch.update(doc.reference, {'is_active': false});
      }

      await batch.commit();

      // -----------------------------------
      // STEP 3 → Save new active item
      // -----------------------------------
      await docRef.set({
        'docId': docRef.id,
        'userId': user.uid,
        'type': 'lost_item',
        'summary': summary,
        'tags': tags,
        'key_points': keyPoints.join(''),
        'location': geoPoint,
        'location_address': _locationAddress,
        'is_active': true,
        'timestamp': Timestamp.now(),
        'images': imageUrls,
      });

      // UI success
      _showSnackBar('Item Listed Successfully!');

      setState(() {
        _pickedImages = [];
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
    if(!mounted) return;
    final theme = Theme.of(context);
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(message),
      backgroundColor: isError ? theme.colorScheme.error : Colors.green.shade700,
    ));
  }

  // ------------------------------------------------------------------
  // UI BUILD
  // ------------------------------------------------------------------
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;

    final bool isStepTwo = _pendingMetadata != null;
    final bool hasImages = _pickedImages.isNotEmpty;

    // Dynamic Button properties
    String buttonText = "1. Select Images First";
    Color buttonColor = theme.disabledColor;
    Color foregroundColor = colorScheme.onSurface;
    IconData buttonIcon = Icons.image_search;

    if (hasImages) {
      if (isStepTwo) {
        buttonText = "2. List Lost Item";
        buttonColor = Colors.blue;
        foregroundColor = Colors.white;
        buttonIcon = Icons.check_circle;
      } else {
        buttonText = "1. Analyze Image";
        buttonColor = colorScheme.primary;
        foregroundColor = colorScheme.onPrimary;
        buttonIcon = Icons.auto_awesome;
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('List Lost Item',
            style: TextStyle(color: colorScheme.onSurface, fontWeight: FontWeight.bold)
        ),
        backgroundColor: colorScheme.surface,
        elevation: 0.5,
        iconTheme: IconThemeData(color: colorScheme.onSurface),
      ),
      backgroundColor: colorScheme.surface,
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[

                // IMAGE PREVIEW AREA
                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    height: 200,
                    decoration: BoxDecoration(
                      color: colorScheme.surfaceVariant.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.outlineVariant, width: 2),
                    ),
                    child: _pickedImages.isEmpty
                        ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo, size: 40, color: colorScheme.outline),
                        const SizedBox(height: 10),
                        Text("Tap to add photos",
                            style: TextStyle(color: colorScheme.onSurfaceVariant, fontWeight: FontWeight.bold)
                        ),
                      ],
                    )
                        : ListView.builder(
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.all(8),
                      itemCount: _pickedImages.length,
                      itemBuilder: (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Stack(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(_pickedImages[index], height: 180, width: 180, fit: BoxFit.cover),
                              ),
                              if (index == 0)
                                Positioned(
                                  bottom: 0, left: 0, right: 0,
                                  child: Container(
                                    color: Colors.black54,
                                    padding: const EdgeInsets.symmetric(vertical: 4),
                                    child: const Text("Tap to change",
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: Colors.white, fontSize: 10)
                                    ),
                                  ),
                                )
                            ],
                          ),
                        );
                      },
                    ),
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
                        "Select the location where it was last seen or lost for best findings.",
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

                const SizedBox(height: 24),

                // METADATA PREVIEW (Step 2 Only)
                if (isStepTwo) ...[
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colorScheme.primaryContainer.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: colorScheme.primaryContainer),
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
                        Divider(color: colorScheme.primary.withOpacity(0.2)),
                        Text(_pendingMetadata!['summary'] ?? '',
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                        ),
                        const SizedBox(height: 8),
                        Text(
                            "Detected: ${_pendingMetadata!['color_primary']} • ${_pendingMetadata!['category']}",
                            style: TextStyle(color: colorScheme.onSurfaceVariant)
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          children: (_pendingMetadata!['tags'] as List).take(4).map((t) =>
                              Chip(
                                label: Text(t, style: const TextStyle(fontSize: 11)),
                                materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                                backgroundColor: colorScheme.surface,
                                side: BorderSide(color: colorScheme.outlineVariant),
                              )
                          ).toList(),
                        )
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // MAIN ACTION BUTTON
                SizedBox(
                  height: 55,
                  child: ElevatedButton(
                    onPressed: _isLoading || !hasImages ? null : _handleMainButtonPress,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: buttonColor,
                      foregroundColor: foregroundColor,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 2,
                    ),
                    child: _isLoading
                        ? Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        SizedBox(width: 20, height: 20,
                            child: CircularProgressIndicator(color: foregroundColor, strokeWidth: 2)
                        ),
                        const SizedBox(width: 12),
                        const Text("Processing Image...",
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                        ),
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
                      "Changing the image will reset the analysis.",
                      textAlign: TextAlign.center,
                      style: TextStyle(color: colorScheme.onSurfaceVariant, fontSize: 12),
                    ),
                  ),
              ],
            ),
          ),

          if (_isLoading)
            Container(color: theme.shadowColor.withOpacity(0.1)),
        ],
      ),
    );
  }

}