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

  const FindingItemCardMap({
    super.key,
    required this.imageUrl,
    required this.summary,
    required this.location,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final LatLng target =
    LatLng(location.latitude, location.longitude);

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ================= MINI MAP =================
          SizedBox(
            height: 180,
            child: ClipRRect(
              borderRadius:
              const BorderRadius.vertical(top: Radius.circular(20)),
              child: Stack(
                children: [
                  GoogleMap(
                    initialCameraPosition: CameraPosition(
                      target: target,
                      zoom: 15,
                    ),
                    zoomControlsEnabled: false,
                    myLocationButtonEnabled: false,
                    liteModeEnabled: true, // 🔑 smooth + cheap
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
                // SizedBox(
                //   width: 14,
                //   height: 14,
                //   child: CircularProgressIndicator(
                //     strokeWidth: 2,
                //     color: scheme.primary,
                //   ),
                // ),
               // const SizedBox(width: 10),
                Text(
                  "AI is searching nearby",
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
    );
  }
}
