import 'dart:math';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';

class NearbyLostItemsProvider extends ChangeNotifier {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // ===== STATE =====
  final List<QueryDocumentSnapshot<Map<String, dynamic>>> _items = [];
  bool _isLoading = false;
  bool _hasMore = true;

  DocumentSnapshot? _lastDoc;

  Position? _position;
  double _radiusKm = 12;

  static const int _pageSize = 10;

  // ===== GETTERS =====
  List<QueryDocumentSnapshot<Map<String, dynamic>>> get items => _items;
  bool get isLoading => _isLoading;
  bool get hasMore => _hasMore;
  double get radiusKm => _radiusKm;

  // ===== LOCATION =====
  Future<void> setPosition(Position position) async {
    _position = position;
    await refresh();
  }

  // ===== RADIUS =====
  Future<void> setRadius(double radius) async {
    _radiusKm = radius;
    await refresh();
  }

  // ===== REFRESH =====
  Future<void> refresh() async {
    _items.clear();
    _lastDoc = null;
    _hasMore = true;
    notifyListeners();
    await fetchNext();
  }

  // ===== FETCH NEXT PAGE =====
  Future<void> fetchNext() async {
    if (_isLoading || !_hasMore || _position == null) return;

    _isLoading = true;
    notifyListeners();

    Query<Map<String, dynamic>> query = _firestore
        .collection('all_items')
        .where('type', isEqualTo: 'lost_item')
        .orderBy('timestamp', descending: true)
        .limit(_pageSize);

    if (_lastDoc != null) {
      query = query.startAfterDocument(_lastDoc!);
    }

    final snapshot = await query.get();

    if (snapshot.docs.isEmpty) {
      _hasMore = false;
      _isLoading = false;
      notifyListeners();
      return;
    }

    final filtered = snapshot.docs.where((doc) {
      final GeoPoint point = doc['location'];
      final distance = _distanceKm(
        _position!.latitude,
        _position!.longitude,
        point.latitude,
        point.longitude,
      );
      return distance <= _radiusKm;
    }).toList();

    _items.addAll(filtered);
    _lastDoc = snapshot.docs.last;

    if (snapshot.docs.length < _pageSize) {
      _hasMore = false;
    }

    _isLoading = false;
    notifyListeners();
  }

  // ===== DISTANCE =====
  double _degToRad(double deg) => deg * (pi / 180);

  double _distanceKm(double lat1, double lon1, double lat2, double lon2) {
    const earthRadius = 6371;
    final dLat = _degToRad(lat2 - lat1);
    final dLon = _degToRad(lon2 - lon1);

    final a = sin(dLat / 2) * sin(dLat / 2) +
        cos(_degToRad(lat1)) *
            cos(_degToRad(lat2)) *
            sin(dLon / 2) *
            sin(dLon / 2);

    return earthRadius * 2 * atan2(sqrt(a), sqrt(1 - a));
  }
}
