import 'package:flutter/material.dart';
import '../services/local_db.dart';

class AdminProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();

  Map<String, dynamic> _stats = {};
  List<String> _growthLabels = [];
  List<int> _growthData = [];
  List<dynamic> _recentUsers = [];
  List<dynamic> _popularItems = [];
  List<dynamic> _categories = [];
  bool _antiMalpracticeEnabled = true;

  bool _isLoading = false;
  String? _errorMessage;

  Map<String, dynamic> get stats => _stats;
  List<String> get growthLabels => _growthLabels;
  List<int> get growthData => _growthData;
  List<dynamic> get recentUsers => _recentUsers;
  List<dynamic> get popularItems => _popularItems;
  List<dynamic> get categories => _categories;
  bool get antiMalpracticeEnabled => _antiMalpracticeEnabled;

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchAdminDashboard() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final usersBox = _db.usersBox;
      final attemptsBox = _db.attemptsBox;
      final eventsBox = _db.eventsBox;
      final categoriesBox = _db.categoriesBox;

      int totalCandidates = 0;
      int totalRecruiters = 0;
      int totalAdmins = 0;

      final List<dynamic> allUsers = [];

      for (var key in usersBox.keys) {
        final Map<dynamic, dynamic>? uData = usersBox.get(key);
        if (uData != null) {
          allUsers.add(uData);
          if (uData['is_superuser'] == true) {
            totalAdmins++;
          } else if (uData['is_company'] == true) {
            totalRecruiters++;
          } else {
            totalCandidates++;
          }
        }
      }

      // Sort users by id descending to get recent users
      allUsers.sort((a, b) => (b['id'] ?? 0).compareTo(a['id'] ?? 0));
      _recentUsers = allUsers.take(5).map((e) => {
        'id': e['id'],
        'username': e['username'],
        'email': e['email'],
        'is_company': e['is_company'] == true,
        'level': e['level'] ?? 1,
      }).toList();

      // Growth charts
      _growthLabels = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun'];
      _growthData = [10, 25, 45, 75, 120, totalCandidates + totalRecruiters];

      // Popular items
      _popularItems = [
        {'name': 'Golden Profile Frame', 'buy_count': 12},
        {'name': 'Refill Lives', 'buy_count': 35},
        {'name': 'Purple Neon Badge', 'buy_count': 5},
      ];

      // Categories
      final List<dynamic> localCats = [];
      for (var key in categoriesBox.keys) {
        final Map<dynamic, dynamic>? cat = categoriesBox.get(key);
        if (cat != null) {
          localCats.add(Map<String, dynamic>.from(cat));
        }
      }
      _categories = localCats;

      _stats = {
        'total_candidates': totalCandidates,
        'total_companies': totalRecruiters,
        'total_tests_attempted': attemptsBox.length,
        'total_events_created': eventsBox.length,
      };

    } catch (e) {
      _errorMessage = 'Failed to load local admin dashboard stats: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> toggleMalpractice() async {
    _antiMalpracticeEnabled = !_antiMalpracticeEnabled;
    notifyListeners();
    return true;
  }

  Future<bool> deleteUser(int userId) async {
    _isLoading = true;
    notifyListeners();

    try {
      final usersBox = _db.usersBox;
      dynamic keyToDelete;

      for (var key in usersBox.keys) {
        final Map<dynamic, dynamic>? uData = usersBox.get(key);
        if (uData != null && uData['id'] == userId) {
          keyToDelete = key;
          break;
        }
      }

      if (keyToDelete != null) {
        await usersBox.delete(keyToDelete);
        await fetchAdminDashboard();
        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'User not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Failed to delete user locally: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }
}
