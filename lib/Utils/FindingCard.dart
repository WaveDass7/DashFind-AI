import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:dashfindai/Utils/ImageMarker.dart';
import 'package:dashfindai/Utils/ProximityRadar.dart';
import 'package:dashfindai/Utils/mapStyle.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
class FindingItemCardMap extends StatelessWidget {
  final String? imageUrl;
  final String summary;
  final GeoPoint location;
  final String type; // 🔥 NEW FIELD

  const FindingItemCardMap({
    super.key,
    required this.imageUrl,
    required this.summary,
    required this.location,
    required this.type, // 🔥 NEW FIELD
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final LatLng target = LatLng(location.latitude, location.longitude);
    // ====== STATUS TEXT BASED ON TYPE ======
    String statusText = "";

    if (type == "found_item") {
      statusText = "AI is finding the owner";
    } else if (type == "lost_item" || type == "lost_item_prompt") {
      statusText = "AI searching if someone found it";
    }



    // ====== LABEL BASED ON TYPE ======
    String labelText = "";
    Color labelColor = Colors.grey;

    if (type == "found_item") {
      labelText = "Found Item";
      labelColor = Colors.blueAccent;
    } else if (type == "lost_item" || type == "lost_item_prompt") {
      labelText = "Lost Item";
      labelColor = Colors.red;
    }

    return Container(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: scheme.shadow.withOpacity(0.12),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Stack(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ================= MINI MAP =================
              SizedBox(
                height: 180,
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
                  child: Stack(
                    children: [
                      GoogleMap(
                        initialCameraPosition: CameraPosition(
                          target: target,
                          zoom: 15,
                        ),
                        zoomControlsEnabled: false,
                        myLocationButtonEnabled: false,
                        liteModeEnabled: true,
                        onMapCreated: (controller) {
                          if (isDark) {
                            controller.setMapStyle(MapStyles.dark);
                          }
                        },
                      ),

                      // ===== RADAR + MARKER =====
                      Center(
                        child: SizedBox(
                          width: 140,
                          height: 140,
                          child: Stack(
                            alignment: Alignment.center,
                            children: [
                              ProximityRadar(
                                color: scheme.primary,
                                size: 140,
                              ),
                              if (imageUrl != null)
                                ImageMapMarker(imageUrl: imageUrl!)
                              else
                                const Icon(
                                  Icons.location_on,
                                  size: 44,
                                  color: Colors.red,
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // ================= SEARCH STATUS =================
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 6),
                child: Row(
                  children: [
                    Text(
                      statusText,
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),

                  ],
                ),
              ),

              // ================= SUMMARY =================
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
                child: Text(
                  summary,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: 15,
                  ),
                ),
              ),
            ],
          ),

          // ===== LABEL OVERLAY (TOP-LEFT) =====
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: labelColor.withOpacity(0.85),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                labelText,
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
