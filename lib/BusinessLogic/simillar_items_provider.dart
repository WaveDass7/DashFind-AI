import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SimilarItemsProvider extends ChangeNotifier {
  bool _isScanning = false;
  String? _error;
  List<dynamic> _similarItems = [];

  bool get isScanning => _isScanning;
  String? get error => _error;
  List<dynamic> get similarItems => _similarItems;

  Future<void> scanForSimilarItems(Map<String, dynamic>? referenceItem) async {
    if (referenceItem == null) {
      _error = "No reference item found to match against.";
      notifyListeners();
      return;
    }

    _isScanning = true;
    _error = null;
    _similarItems = []; // Clear previous results
    notifyListeners();

    try {
      final HttpsCallable callable = FirebaseFunctions.instance.httpsCallable('getSimilarLostItems');

      // Sending payload. Note: use 'id' or 'docId' based on your Firestore structure
      final result = await callable.call({
        'itemId': referenceItem['id'] ?? referenceItem['docId'],
        'category': referenceItem['category'],
      });

      final data = result.data;

      if (data != null && data is Map) {
        // --- DEFENSIVE PARSING ---
        // We check for all possible keys the backend might be sending
        final dynamic rawList = data['similar'] ??      // original dummy key
            data['simillar'] ??     // typo version
            data['results'] ??       // standard version
            data['matches'];         // alternative

        if (rawList is List) {
          _similarItems = rawList;
        } else {
          _similarItems = [];
          debugPrint("Cloud Function returned success but no list found in: $data");
        }
      }
    } catch (e) {
      _error = e.toString();
      debugPrint("SimilarItemsProvider Error: $e");
    } finally {
      _isScanning = false;
      notifyListeners();
    }
  }
}