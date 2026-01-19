import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart' hide Settings;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:geocoding/geocoding.dart';
import 'package:provider/provider.dart';
import '../../BusinessLogic/ProfileProvider.dart';
import '../Login/VerifyFaceWithAI.dart';
import 'Settings.dart';


class Profile extends StatelessWidget {
  const Profile({super.key});

  void _showKarmaInfo(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) {
        return Container(
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 40,
                height: 5,
                decoration: BoxDecoration(
                  color: Colors.grey[300],
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 25),

              const Text(
                "What is Good Karma?",
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF6D0EB5),
                ),
              ),
              const SizedBox(height: 10),
              const Text(
                "Your kindness pays off. Here is how it works:",
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.grey, fontSize: 14),
              ),
              const SizedBox(height: 30),

              _buildKarmaStep(
                icon: Icons.assignment_return_rounded,
                color: Colors.green,
                text: "For every item you return you get good karma",
              ),
              const Divider(height: 30, thickness: 0.5),

              _buildKarmaStep(
                icon: Icons.search_rounded,
                color: Colors.blue,
                text: "For every item you list as found you get good karma",
              ),
              const Divider(height: 30, thickness: 0.5),

              _buildKarmaStep(
                icon: Icons.auto_awesome,
                color: Colors.amber,
                text: "With enough good karma you can get free lost item listing",
                isHighlight: true,
              ),
              const SizedBox(height: 40),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pop(context),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6D0EB5),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  child: const Text(
                    "Got it!",
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(height: 10),
            ],
          ),
        );
      },
    );
  }

  static Widget _buildKarmaStep({
    required IconData icon,
    required Color color,
    required String text,
    bool isHighlight = false,
  }) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: color.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: color, size: 26),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 15,
              fontWeight: isHighlight ? FontWeight.w700 : FontWeight.w500,
              color: isHighlight ? Colors.black87 : Colors.black54,
            ),
          ),
        ),
      ],
    );
  }

  static Widget _buildKarmaBadge(String karma) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.auto_awesome, size: 12, color: Colors.amber),
          const SizedBox(width: 4),
          Text(
            karma,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerificationPrompt(BuildContext context, String profileImage) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(Icons.info_outline, color: Colors.amberAccent, size: 16),
          const SizedBox(width: 8),
          const Expanded(
            child: Text(
              "Account not verified",
              style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w500),
            ),
          ),
          SizedBox(
            height: 28,
            child: TextButton(
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => VerifyFaceWithAI(networkImageUrl: profileImage),
                  ),
                );
              },
              style: TextButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: Colors.blueAccent,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              child: const Text(
                "Verify",
                style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVerifiedStatus() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withOpacity(0.1)),
      ),
      child: const Row(
        children: [
          Icon(Icons.verified_rounded, color: Colors.white, size: 18),
          SizedBox(width: 8),
          Text(
            "Verified User",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = context.watch<ProfileProvider>();  // GLOBAL STATE
    final scheme = Theme.of(context).colorScheme;

    if (profile.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: scheme.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        centerTitle: false,
        elevation: 0,
        backgroundColor: Colors.transparent,
        title: Text(
          'Profile',
          style: TextStyle(fontSize: 25, color: scheme.onSurface),
        ),
        actions: [
          IconButton(
            icon: Icon(Icons.settings, color: scheme.onSurface),
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const Settings()));
            },
          ),
        ],
      ),
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverAppBar(
            backgroundColor: Colors.transparent,
            automaticallyImplyLeading: false,
            expandedHeight: 220,
            flexibleSpace: FlexibleSpaceBar(
              background: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF6D0EB5), Color(0xFF4059F1)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          CachedNetworkImage(
                            imageUrl: profile.profileImageUrl,
                            imageBuilder: (context, imageProvider) => Container(
                              width: 65,
                              height: 65,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white24, width: 2),
                                image: DecorationImage(image: imageProvider, fit: BoxFit.cover),
                              ),
                            ),
                            placeholder: (_, __) => const SizedBox(
                              width: 65,
                              height: 65,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            ),
                            errorWidget: (_, __, ___) =>
                            const CircleAvatar(radius: 32, child: Icon(Icons.person)),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  profile.fullName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 19,
                                    fontWeight: FontWeight.bold,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                _buildKarmaBadge(profile.goodKarma.toString()),
                              ],
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      Row(
                        children: [
                          const Icon(Icons.location_on_rounded,
                              color: Colors.white70, size: 14),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              "${profile.locality}  •  S/o ${profile.fathersName}",
                              style: const TextStyle(
                                color: Colors.white70,
                                fontSize: 12.5,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                      const Spacer(),

                      profile.photoVerified
                          ? _buildVerifiedStatus()
                          : _buildVerificationPrompt(context, profile.profileImageUrl),
                    ],
                  ),
                ),
              ),
            ),
          ),

          const MyItemsWithSelectorSliver(),
        ],
      ),
    );
  }
}

/* ================= FILTER ENUM ================= */

enum ItemFilter { all, found, lost, recovered }

class MyItemsWithSelectorSliver extends StatefulWidget {
  const MyItemsWithSelectorSliver({super.key});

  @override
  State<MyItemsWithSelectorSliver> createState() =>
      _MyItemsWithSelectorSliverState();
}

class _MyItemsWithSelectorSliverState
    extends State<MyItemsWithSelectorSliver> {
  ItemFilter _selectedFilter = ItemFilter.all;
  late Future<QuerySnapshot<Map<String, dynamic>>> _future;

  final Map<String, String> _locationCache = {};
  late final profile = context.watch<ProfileProvider>();



  @override
  void initState() {
    super.initState();
    _future = _fetchItems();
  }
  Future<QuerySnapshot<Map<String, dynamic>>> _fetchItems() {
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final col = FirebaseFirestore.instance
        .collection('all_items')
        .where('userId', isEqualTo: uid);

    if (_selectedFilter == ItemFilter.all) {
      return col.orderBy('timestamp', descending: true).get();
    }

    if (_selectedFilter == ItemFilter.found) {
      return col
          .where('type', isEqualTo: 'found_item')
          .orderBy('timestamp', descending: true)
          .get();
    }

    if (_selectedFilter == ItemFilter.recovered) {
      return col
          .where('type', isEqualTo: 'recovered_item')
          .orderBy('timestamp', descending: true)
          .get();
    }

    // LOST FILTER — supports lost_item + lost_item_prompt
    if (_selectedFilter == ItemFilter.lost) {
      return col
          .where('type', whereIn: ['lost_item', 'lost_item_prompt'])
          .orderBy('timestamp', descending: true)
          .get();
    }

    throw UnimplementedError();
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
      case ItemFilter.all:
        return "No items yet 📦";
      case ItemFilter.found:
        return "No found items yet 🧐";
      case ItemFilter.lost:
        return "No lost items yet 😔";
      case ItemFilter.recovered:
        return "No recovered items yet 🎉";
    }
  }

  Future<String> _resolveLocation(GeoPoint geo, String docId) async {
    if (_locationCache.containsKey(docId)) {
      return _locationCache[docId]!;
    }

    try {
      final placemarks =
      await placemarkFromCoordinates(geo.latitude, geo.longitude);

      if (placemarks.isEmpty) return "Location unavailable";

      final p = placemarks.first;
      final resolved = [
        p.subLocality,
        p.locality,
      ].where((e) => e != null && e!.isNotEmpty).join(', ');

      _locationCache[docId] =
      resolved.isNotEmpty ? resolved : "Location unavailable";

      return _locationCache[docId]!;
    } catch (_) {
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
            padding: const EdgeInsets.fromLTRB(15, 8, 15, 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 6,
              children: ItemFilter.values.map((filter) {
                final selected = _selectedFilter == filter;
                return ChoiceChip(
                  label: Text(
                    filter.name.toUpperCase(),
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: selected ? scheme.onPrimary : scheme.onSurface,
                    ),
                  ),
                  selected: selected,
                  selectedColor: scheme.primary,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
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
              QueryDocumentSnapshot<Map<String, dynamic>>? activeDoc;

              for (var d in docs) {
                final data = d.data();
                if (data['is_active'] == true) {
                  activeDoc = d;
                  break;
                }
              }

              List<Widget> items = [];

              // 🔥 ADD AI ACTIVE WIDGET FIRST
              if (activeDoc != null) {
                items.add(
                    _buildActiveItemAIWidget(
                      activeDoc.data(),
                      scheme,
                          () => _deactivateItem(activeDoc!.id),
                    ),
                );
              }

              // 🔥 NOW ADD NORMAL ITEMS (SKIPPING ACTIVE ONE)
              for (var doc in docs) {
                if (activeDoc != null && doc.id == activeDoc.id) continue;

                final data = doc.data();
                final images = data['images'] ?? [];
                final summary = data['summary'] ?? 'Item Summary';
                final GeoPoint? geo = data['location'];
                final bool isActive = data['is_active'] ?? false;

                items.add(
                  Padding(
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
                          Padding(
                            padding: const EdgeInsets.fromLTRB(8, 8, 8, 8),
                            child: _buildItemTypeTag(data['type'], scheme),
                          ),

                          if (images.isNotEmpty)
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(18),
                              ),
                              child: GridView.builder(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: images.length > 4 ? 4 : images.length,
                                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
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
                              crossAxisAlignment: CrossAxisAlignment.start,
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
                                if (geo != null)
                                  FutureBuilder<String>(
                                    future: _resolveLocation(geo, doc.id),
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
                                              snap.data ?? "Resolving location...",
                                              style: TextStyle(
                                                fontSize: 13,
                                                color: scheme.primary,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              overflow: TextOverflow.ellipsis,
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
                            isLatest: false,
                            isActive: isActive,
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }

              return Column(children: items);
            },
          ),
        ],
      ),
    );

  }

  Widget _buildItemTypeTag(String type, ColorScheme scheme) {
    Color bg;
    String label;

    switch (type) {
      case 'lost_item':
      case 'lost_item_prompt':
        bg = Colors.red.withOpacity(0.15);
        label = "LOST ITEM";
        break;

      case 'found_item':
        bg = Colors.blue.withOpacity(0.15);
        label = "FOUND ITEM";
        break;

      case 'recovered_item':
        bg = Colors.green.withOpacity(0.15);
        label = "RECOVERED";
        break;

      default:
        bg = Colors.grey.withOpacity(0.2);
        label = "UNKNOWN";
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: scheme.onSurface,
        ),
      ),
    );
  }
  Widget _buildActiveItemAIWidget(
      Map<String, dynamic> data,
      ColorScheme scheme,
      VoidCallback onDeactivate,
      ) {
    final images = data['images'] ?? [];
    final summary = data['summary'] ?? "Active Item";

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 10, 16, 12),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: scheme.surfaceVariant.withOpacity(0.32),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: scheme.outline.withOpacity(0.22),
          width: 1,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // IMAGE
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: images.isNotEmpty
                ? CachedNetworkImage(
              imageUrl: images.first,
              width: 70,
              height: 70,
              fit: BoxFit.cover,
            )
                : Container(
              width: 70,
              height: 70,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: scheme.surface.withOpacity(0.35),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(
                Icons.image_outlined,
                size: 26,
                color: scheme.onSurface.withOpacity(0.55),
              ),
            ),
          ),

          const SizedBox(width: 14),

          // RIGHT SIDE
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // STATUS
                Row(
                  children: [
                    Container(
                      width: 8,
                      height: 8,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.greenAccent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      "AI Tracking Active",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: scheme.primary,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                // SUMMARY
                Text(
                  summary,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: scheme.onSurface,
                    height: 1.2,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),

                const SizedBox(height: 12),

                // SCAN BAR
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: SizedBox(height: 6, child: _GradientScanBar()),
                ),

                const SizedBox(height: 14),

                // FIXED FULL-WIDTH BUTTON
                SizedBox(
                  width: double.infinity,
                  height: 38,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      elevation: 0,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: onDeactivate,
                    child: const Text(
                      "Deactivate",
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: 14,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }



  // ================= ACTION BUTTONS (RESTORED) =================
  Widget _buildActionButtons({
    required BuildContext context,
    required String itemType,
    required String docId,
    required bool isLatest,
    required bool isActive,
  }) {
    final scheme = Theme.of(context).colorScheme;

    final bool isLostType =
        itemType == "lost_item" || itemType == "lost_item_prompt";
    final bool isFoundType = itemType == "found_item";

    // ---------------- RECOVERED ITEMS -----------------
    if (itemType == 'recovered_item') {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: Colors.green.withOpacity(0.1),
            borderRadius: BorderRadius.circular(14),
          ),
          child: const Row(
            children: [
              Icon(Icons.check_circle, color: Colors.green, size: 18),
              SizedBox(width: 8),
              Text(
                "Item recovered successfully",
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.green,
                ),
              ),
            ],
          ),
        ),
      );
    }

    // ---------------- ACTIVE SEARCH MODE ----------------
    if (isActive) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Container(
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
                child:_GradientScanBar()
              ),
            ],
          ),
        ),
      );
    }

    // ---------------- REGULAR BUTTONS (Lost + Found) ----------------
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Wrap(
        alignment: WrapAlignment.start,
        spacing: 10,
        runSpacing: 10,
        children: [
          // DELETE BUTTON
          TextButton.icon(
            icon: Icon(Icons.delete_outline, size: 18, color: scheme.error),
            label: Text(
              "Delete",
              style: TextStyle(color: scheme.error, fontWeight: FontWeight.w500),
            ),
            onPressed: () => _handleDelete(docId),
          ),

          // ---------------- LOST & FOUND BOTH: Edit + Activate ----------------
          if (isLostType || isFoundType) ...[
            OutlinedButton.icon(
              icon: const Icon(Icons.edit_outlined, size: 18),
              label: const Text("Edit"),
              onPressed: () {},
            ),

            FilledButton.icon(
              icon: const Icon(Icons.search, size: 18),
              label: const Text("Find Now"),
              onPressed: () => _activateItem(docId),
            ),
          ],
        ],
      ),
    );
  }

  Future<void> _activateItem(String docId) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final col = FirebaseFirestore.instance.collection('all_items');

    final batch = FirebaseFirestore.instance.batch();

    // Disable all other items of this user
    final allDocs = await col.where('userId', isEqualTo: uid).get();
    for (var d in allDocs.docs) {
      batch.update(d.reference, {'is_active': false});
    }

    // Activate this specific item
    batch.update(col.doc(docId), {'is_active': true});

    await batch.commit();

    setState(() {
      _future = _fetchItems();
    });
  }

  Future<void> _deactivateItem(String docId) async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final col = FirebaseFirestore.instance.collection('all_items');

    final batch = FirebaseFirestore.instance.batch();

    // deactivate all
    final docs = await col.where('userId', isEqualTo: uid).get();
    for (var d in docs.docs) {
      batch.update(d.reference, {'is_active': false});
    }

    await batch.commit();

    setState(() {
      _future = _fetchItems();
    });
  }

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


class _GradientScanBar extends StatefulWidget {
  const _GradientScanBar();

  @override
  State<_GradientScanBar> createState() => _GradientScanBarState();
}

class _GradientScanBarState extends State<_GradientScanBar>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;


  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    return SizedBox(
      height: 6,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (_, __) {
          return ShaderMask(
            shaderCallback: (bounds) {
              return LinearGradient(
                colors: const [
                  Color(0xFF3B82F6),
                  Color(0xFF8B5CF6),
                  Color(0xFFEC4899),
                ],
                stops: [
                  _controller.value - 0.3,
                  _controller.value,
                  _controller.value + 0.3,
                ],
              ).createShader(bounds);
            },
            child: LinearProgressIndicator(
              backgroundColor:
              scheme.surfaceContainerHighest.withOpacity(0.6),
            ),
          );
        },
      ),
    );
  }
}