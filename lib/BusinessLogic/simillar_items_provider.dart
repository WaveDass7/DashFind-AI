import 'package:flutter/material.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SimilarItemsProvider extends ChangeNotifier {
  // --- State Variables ---
  bool _isLoading = true;
  String? _error;
  Map<String, dynamic>? _latestItem;
  List<dynamic> _similarItems = [];
  String? _searchStrategy;

  // Getters
  bool get isLoading => _isLoading;
  String? get error => _error;
  Map<String, dynamic>? get latestItem => _latestItem;
  List<dynamic> get similarItems => _similarItems;
  String? get searchStrategy => _searchStrategy;

  SimilarItemsProvider();

  // In SimilarItemsProvider.dart

  Future<void> fetchItems() async {
    if (FirebaseAuth.instance.currentUser == null) return;

    _isLoading = true;
    _error = null;
    notifyListeners(); // Updates UI to show spinner

    try {
      final result = await FirebaseFunctions.instance
          .httpsCallable('getSimilarLostItems')
          .call();

      final data = result.data as Map<dynamic, dynamic>?;

      if (data != null) {
        _latestItem = data['latest'] != null ? Map<String, dynamic>.from(data['latest']) : null;

        // Safety check for list
        final list = data['similar'] as List?;
        _similarItems = list ?? [];

        _searchStrategy = data['debug_strategy'];
      }
    } catch (e) {
      _error = e.toString();
    } finally {
      // Ensures loading stops even if error occurs
      _isLoading = false;
      notifyListeners();
    }
  }}