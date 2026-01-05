import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geocoding/geocoding.dart';

import 'My_found_items.dart';
import 'My_items.dart';
import 'Settings.dart';

class Profile extends StatefulWidget {
  const Profile({super.key});

  @override
  State<Profile> createState() => _ProfileState();
}

class _ProfileState extends State<Profile> {
  Future<DocumentSnapshot<Map<String, dynamic>>> _getUserData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    return FirebaseFirestore.instance.collection('Users').doc(uid).get();
  }

  String _maskAadhar(String aadhar) {
    if (aadhar.length < 4) return aadhar;
    return "${aadhar.substring(0, 4)} XX XX XXXX";
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: scheme.background,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Profile',
          style: TextStyle(
            fontSize: 25,
            color: scheme.onSurface,
          ),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: scheme.onSurface),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const Settings()),
              );
            },
          ),
        ],
      ),
      body: FutureBuilder<DocumentSnapshot<Map<String, dynamic>>>(
        future: _getUserData(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final data = snapshot.data!.data()!;
          final fullName =
              "${data['name'] ?? ''} ${data['middleName'] ?? ''}";
          final fathersName = data['fathersName'] ?? '';
          final maskedAadhar = _maskAadhar(data['aadhar'] ?? '');
          final locality = data['locality'] ?? '';
          final profileImage = data['profileImageUrl'] ?? '';

          return CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              // ================= PROFILE HEADER =================
              SliverAppBar(
                backgroundColor: Colors.transparent,
                automaticallyImplyLeading: false,
                expandedHeight: 280,
                flexibleSpace: FlexibleSpaceBar(
                  background: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                    child: Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF6D0EB5), Color(0xFF4059F1)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.12),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              CircleAvatar(
                                radius: 41,
                                backgroundImage:
                                NetworkImage(profileImage),
                              ),
                              const SizedBox(width: 18),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                  CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      fullName,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 22,
                                        fontWeight: FontWeight.w800,
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      maskedAadhar,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const Spacer(),
                          Row(
                            children: [
                              const Icon(Icons.location_on,
                                  color: Colors.white70, size: 16),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  locality,
                                  style: const TextStyle(
                                    color: Colors.white70,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "S/o $fathersName",
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // ================= ITEMS =================
              const MyItemsWithSelectorSliver(),
            ],
          );
        },
      ),
    );
  }
}

enum ItemFilter { found, lost, recovered }

class MyItemsWithSelectorSliver extends StatefulWidget {
  const MyItemsWithSelectorSliver({super.key});

  @override
  State<MyItemsWithSelectorSliver> createState() =>
      _MyItemsWithSelectorSliverState();
}

class _MyItemsWithSelectorSliverState
    extends State<MyItemsWithSelectorSliver> {
  ItemFilter _selectedFilter = ItemFilter.found;
  late Future<QuerySnapshot<Map<String, dynamic>>> _future;

  /// Cache for resolved locations (docId → string)
  final Map<String, String> _locationCache = {};

  @override
  void initState() {
    super.initState();
    _future = _fetchItems();
  }

  Future<QuerySnapshot<Map<String, dynamic>>> _fetchItems() {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final String type;
    switch (_selectedFilter) {
      case ItemFilter.found:
        type = 'found_item';
        break;
      case ItemFilter.lost:
        type = 'lost_item';
        break;
      case ItemFilter.recovered:
        type = 'recovered_item';
        break;
    }

    return FirebaseFirestore.instance
        .collection('all_items')
        .where('userId', isEqualTo: uid)
        .where('type', isEqualTo: type)
        .orderBy('timestamp', descending: true)
        .get();
  }

  void _onFilterChanged(ItemFilter filter) {
    if (_selectedFilter == filter) return;
    setState(() {
      _selectedFilter = filter;
      _future = _fetchItems();
    });
  }

  String _emptyText() {
    switch (_selectedFilter) {
      case ItemFilter.found:
        return "No found items yet 🧐";
      case ItemFilter.lost:
        return "No lost items yet 😔";
      case ItemFilter.recovered:
        return "No recovered items yet 🎉";
    }
  }

  // ================= GEO → ADDRESS =================

  Future<String> _resolveLocation(
      GeoPoint geo,
      String docId,
      ) async {
    if (_locationCache.containsKey(docId)) {
      return _locationCache[docId]!;
    }

    try {
      final List<Placemark> placemarks =
      await placemarkFromCoordinates(
        geo.latitude,
        geo.longitude,
      );

      if (placemarks.isEmpty) {
        return "Location unavailable";
      }

      final Placemark p = placemarks.first;

      final String area =
      p.subLocality?.trim().isNotEmpty == true
          ? p.subLocality!
          : '';

      final String city =
      p.locality?.trim().isNotEmpty == true
          ? p.locality!
          : '';

      final String resolved =
      [area, city].where((e) => e.isNotEmpty).join(', ');

      _locationCache[docId] =
      resolved.isNotEmpty ? resolved : "Location unavailable";

      return _locationCache[docId]!;
    } catch (e) {
      return "Location unavailable";
    }
  }


  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SliverList(
      delegate: SliverChildListDelegate.fixed(
        [
          // ================= FILTER CHIPS =================
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Wrap(
              spacing: 10,
              children: ItemFilter.values.map((filter) {
                return ChoiceChip(
                  label: Text(filter.name.toUpperCase()),
                  selected: _selectedFilter == filter,
                  selectedColor: scheme.primary,
                  labelStyle: TextStyle(
                    color: _selectedFilter == filter
                        ? scheme.onPrimary
                        : scheme.onSurface,
                  ),
                  onSelected: (_) => _onFilterChanged(filter),
                );
              }).toList(),
            ),
          ),

          // ================= ITEMS =================
          FutureBuilder<QuerySnapshot<Map<String, dynamic>>>(
            future: _future,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.only(top: 120),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return Padding(
                  padding: const EdgeInsets.only(top: 120),
                  child: Center(
                    child: Text(
                      _emptyText(),
                      style: TextStyle(
                        color: scheme.onSurface.withOpacity(0.6),
                      ),
                    ),
                  ),
                );
              }

              final docs = snapshot.data!.docs;

              return Column(
                children: List.generate(docs.length, (index) {
                  final doc = docs[index];
                  final data = doc.data();
                  final images = data['images'] ?? [];
                  final summary = data['summary'] ?? 'Item Summary';
                  final GeoPoint? geo = data['location'];

                  final bool isLatestLost =
                      _selectedFilter == ItemFilter.lost && index == 0;

                  return Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
                    child: Container(
                      decoration: BoxDecoration(
                        color: scheme.surface,
                        borderRadius: BorderRadius.circular(18),
                        boxShadow: [
                          BoxShadow(
                            color: scheme.shadow.withOpacity(0.08),
                            blurRadius: 12,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (images.isNotEmpty)
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(18),
                              ),
                              child: GridView.builder(
                                shrinkWrap: true,
                                physics:
                                const NeverScrollableScrollPhysics(),
                                itemCount:
                                images.length > 4 ? 4 : images.length,
                                gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                ),
                                itemBuilder: (_, i) {
                                  return CachedNetworkImage(
                                    imageUrl: images[i],
                                    fit: BoxFit.cover,
                                  );
                                },
                              ),
                            ),

                          Padding(
                            padding: const EdgeInsets.all(14),
                            child: Column(
                              crossAxisAlignment:
                              CrossAxisAlignment.start,
                              children: [
                                Text(
                                  summary,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w600,
                                    color: scheme.onSurface,
                                  ),
                                ),
                                const SizedBox(height: 8),

                                // ---------- LOCATION ----------
                                if (geo != null)
                                  FutureBuilder<String>(
                                    future:
                                    _resolveLocation(geo, doc.id),
                                    builder: (context, snap) {
                                      return Row(
                                        children: [
                                          Icon(
                                            Icons.location_on_outlined,
                                            size: 16,
                                            color: scheme.primary,
                                          ),
                                          const SizedBox(width: 6),
                                          Expanded(
                                            child: Text(
                                              snap.data ??
                                                  "Resolving location...",
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: scheme.primary,
                                                fontWeight:
                                                FontWeight.w500,
                                              ),
                                              overflow:
                                              TextOverflow.ellipsis,
                                            ),
                                          ),
                                        ],
                                      );
                                    },
                                  ),
                              ],
                            ),
                          ),

                          _buildActionButtons(
                            context: context,
                            itemType: data['type'],
                            docId: doc.id,
                            isLatest: isLatestLost,
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              );
            },
          ),
        ],
      ),
    );
  }

  // ================= ACTION BUTTONS =================

  Widget _buildActionButtons({
    required BuildContext context,
    required String itemType,
    required String docId,
    required bool isLatest,
  }) {
    final scheme = Theme.of(context).colorScheme;

    if (itemType == 'recovered_item') {
      return const SizedBox.shrink();
    }

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (itemType == 'lost_item' && isLatest)
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: scheme.primary.withOpacity(0.08),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: scheme.primary,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "AI is actively searching nearby",
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.bold,
                          color: scheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      backgroundColor:
                      scheme.primary.withOpacity(0.15),
                      valueColor:
                      AlwaysStoppedAnimation(scheme.primary),
                    ),
                  ),
                ],
              ),
            ),

          Row(
            children: [
              TextButton.icon(
                icon: Icon(Icons.delete_outline,
                    size: 18, color: scheme.error),
                label: Text(
                  "Delete",
                  style: TextStyle(color: scheme.error),
                ),
                onPressed: () => _handleDelete(docId),
              ),
              const Spacer(),

              if (itemType == 'lost_item') ...[
                OutlinedButton.icon(
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text("Edit"),
                  onPressed: () {},
                ),
                const SizedBox(width: 8),
                if (!isLatest)
                  FilledButton.icon(
                    icon: const Icon(Icons.radar, size: 18),
                    label: const Text("Activate"),
                    onPressed: () {},
                  ),
              ],

              if (itemType == 'found_item')
                FilledButton.icon(
                  icon: const Icon(Icons.search, size: 18),
                  label: const Text("Start Finding"),
                  onPressed: () {},
                ),
            ],
          ),
        ],
      ),
    );
  }

  // ================= DELETE =================

  Future<void> _handleDelete(String docId) async {
    await FirebaseFirestore.instance
        .collection('all_items')
        .doc(docId)
        .delete();

    setState(() {
      _future = _fetchItems();
    });
  }
}