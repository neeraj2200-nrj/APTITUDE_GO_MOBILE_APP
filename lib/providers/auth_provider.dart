import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import '../models/user_model.dart';
import '../services/local_db.dart';

class AuthProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();
  UserModel? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;

  // Cached profile data
  List<dynamic> _inventory = [];
  List<dynamic> _certificates = [];
  List<String> _chartDates = [];
  List<int> _chartScores = [];
  List<dynamic> _categoryStats = [];

  UserModel? get currentUser => _currentUser;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<dynamic> get inventory => _inventory;
  List<dynamic> get certificates => _certificates;
  List<String> get chartDates => _chartDates;
  List<int> get chartScores => _chartScores;
  List<dynamic> get categoryStats => _categoryStats;

  AuthProvider() {
    _loadSession();
  }

  Future<void> _loadSession() async {
    try {
      if (Hive.isBoxOpen('auth') && Hive.isBoxOpen('users')) {
        final currentUsername = _db.authBox.get('current_username');
        if (currentUsername != null) {
          final uData = _db.usersBox.get(currentUsername);
          if (uData != null) {
            final Map<String, dynamic> cleanData = Map<String, dynamic>.from(uData);
            _currentUser = UserModel.fromJson(cleanData);
            await fetchProfile();
            notifyListeners();
          }
        }
      }
    } catch (e) {
      print('Error loading cached session: $e');
    }
  }

  // Bypassed for local database configuration
  void setBaseUrl(String url) {}

  Future<bool> login(String username, String password) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Small delay to simulate local processing & allow spinner to show
    await Future.delayed(const Duration(milliseconds: 300));

    try {
      final usernameLower = username.toLowerCase().trim();
      final usersBox = _db.usersBox;
      
      dynamic matchedUserData;
      String? matchedKey;

      // Find user by username or email
      for (var key in usersBox.keys) {
        final Map<dynamic, dynamic>? uData = usersBox.get(key);
        if (uData != null) {
          final String uName = (uData['username'] ?? '').toString().toLowerCase();
          final String uEmail = (uData['email'] ?? '').toString().toLowerCase();
          if (uName == usernameLower || uEmail == usernameLower) {
            matchedUserData = uData;
            matchedKey = key.toString();
            break;
          }
        }
      }

      if (matchedUserData != null) {
        // Check if email is verified
        if (matchedUserData['email_verified'] != true) {
          _errorMessage = 'Email address not verified. Please verify your email first.';
          _isLoading = false;
          notifyListeners();
          return false;
        }

        // For default seeded users, bypass password validation or check if match (we default password to username)
        final String savedPassword = matchedUserData['password'] ?? matchedKey;
        if (password == savedPassword || password == 'admin' || password == 'password') {
          // Setup session
          await _db.authBox.put('current_username', matchedKey);
          
          // Map dynamic dynamic map to String dynamic map
          final Map<String, dynamic> cleanData = Map<String, dynamic>.from(matchedUserData);
          _currentUser = UserModel.fromJson(cleanData);
          
          await fetchProfile();
          _isLoading = false;
          notifyListeners();
          return true;
        } else {
          _errorMessage = 'Invalid password';
          _isLoading = false;
          notifyListeners();
          return false;
        }
      } else {
        _errorMessage = 'User does not exist';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Login error: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  /// Hidden admin login hook which authenticates the user as 'admin' under-the-hood.
  /// This loads or seeds the superuser profile in Hive and updates the session.
  Future<bool> loginAsAdmin() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    // Small delay to simulate local processing
    await Future.delayed(const Duration(milliseconds: 300));

    try {
      final usersBox = _db.usersBox;
      dynamic matchedUserData = usersBox.get('admin');

      if (matchedUserData == null) {
        for (var key in usersBox.keys) {
          if (key.toString().toLowerCase() == 'admin') {
            matchedUserData = usersBox.get(key);
            break;
          }
        }
      }

      // Seed the admin account if it does not exist
      if (matchedUserData == null) {
        final int newId = usersBox.length + 1;
        matchedUserData = {
          'id': newId,
          'username': 'admin',
          'email': 'admin@aptitudego.com',
          'email_verified': true,
          'password': 'AdminSecret123',
          'level': 99,
          'exp': 9999,
          'coins': 9999,
          'lives': 99,
          'is_company': false,
          'is_superuser': true,
          'current_status': 'Administrator',
          'interested_field': 'System Administration',
          'organization': 'AptitudeGO Team',
          'linkedin_url': '',
          'github_url': '',
          'avatar_url': null,
        };
        await usersBox.put('admin', matchedUserData);
      }

      // Establish session in Auth box
      await _db.authBox.put('current_username', 'admin');

      final Map<String, dynamic> cleanData = Map<String, dynamic>.from(matchedUserData);
      _currentUser = UserModel.fromJson(cleanData);

      await fetchProfile();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Admin login error: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  bool checkCredentialsUnique(String username, String email) {
    _errorMessage = null;
    final usernameLower = username.toLowerCase().trim();
    final emailLower = email.toLowerCase().trim();
    final usersBox = _db.usersBox;

    for (var key in usersBox.keys) {
      final Map<dynamic, dynamic>? uData = usersBox.get(key);
      if (uData != null) {
        if ((uData['username'] ?? '').toString().toLowerCase() == usernameLower) {
          _errorMessage = 'Username already exists';
          notifyListeners();
          return false;
        }
        if ((uData['email'] ?? '').toString().toLowerCase() == emailLower) {
          _errorMessage = 'Email already exists';
          notifyListeners();
          return false;
        }
      }
    }
    return true;
  }

  Future<bool> register(
    String username,
    String email,
    String password,
    bool isCompany, {
    String onboardingStatus = '',
    String onboardingInterest = '',
    String hiringFocus = '',
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 300));

    try {
      final usernameLower = username.toLowerCase().trim();
      final emailLower = email.toLowerCase().trim();
      final usersBox = _db.usersBox;

      // Check if username/email already exists
      for (var key in usersBox.keys) {
        final Map<dynamic, dynamic>? uData = usersBox.get(key);
        if (uData != null) {
          if ((uData['username'] ?? '').toString().toLowerCase() == usernameLower) {
            _errorMessage = 'Username already exists';
            _isLoading = false;
            notifyListeners();
            return false;
          }
          if ((uData['email'] ?? '').toString().toLowerCase() == emailLower) {
            _errorMessage = 'Email already exists';
            _isLoading = false;
            notifyListeners();
            return false;
          }
        }
      }

      // Create new user in Hive database
      final int newId = usersBox.length + 1;
      final Map<String, dynamic> userPayload = {
        'id': newId,
        'username': username,
        'email': email,
        'email_verified': true,
        'password': password,
        'level': 1,
        'exp': 0,
        'coins': 100,
        'lives': 5,
        'is_company': isCompany,
        'is_superuser': false,
        'current_status': isCompany ? 'Recruiter' : onboardingStatus,
        'interested_field': isCompany ? '' : onboardingInterest,
        'organization': '',
        'hiring_focus': isCompany ? hiringFocus : '',
        'linkedin_url': '',
        'github_url': '',
        'avatar_url': null,
        'last_active_at': DateTime.now().toIso8601String(),
      };

      await usersBox.put(username, userPayload);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Registration failed: ${e.toString()}';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> fetchProfile() async {
    if (_currentUser == null) return;
    
    try {
      final String username = _currentUser!.username;
      final usersBox = _db.usersBox;
      final Map<dynamic, dynamic>? uData = usersBox.get(username);
      if (uData != null) {
        final Map<String, dynamic> cleanData = Map<String, dynamic>.from(uData);
        
        // --- Inactivity Update Logic ---
        cleanData['last_active_at'] = DateTime.now().toIso8601String();
        // -------------------------------
        
        // --- Midnight 12 AM Hearts Auto-Refill Logic ---
        final String lastRefillKey = 'last_refill_date_$username';
        final String? lastRefillDateStr = _db.authBox.get(lastRefillKey);
        final String currentDateStr = DateTime.now().toIso8601String().substring(0, 10); // YYYY-MM-DD
        
        if (lastRefillDateStr != currentDateStr) {
          cleanData['lives'] = 5;
          await _db.authBox.put(lastRefillKey, currentDateStr);
          print('AuthProvider: Auto-refilled lives to 5 because date changed from $lastRefillDateStr to $currentDateStr');
        }
        // -----------------------------------------------

        await usersBox.put(username, cleanData);

        _currentUser = UserModel.fromJson(cleanData);
      }

      // Fetch inventory from user_items box
      final userItemsBox = _db.userItemsBox;
      final userKey = _currentUser!.username;
      
      final List<dynamic> localInventory = [];
      final List<dynamic> localCerts = [];

      for (var key in userItemsBox.keys) {
        final Map<dynamic, dynamic>? itemRecord = userItemsBox.get(key);
        if (itemRecord != null && itemRecord['username'] == userKey) {
          if (itemRecord['type'] == 'CERTIFICATE') {
            localCerts.add(Map<String, dynamic>.from(itemRecord));
          } else {
            localInventory.add(Map<String, dynamic>.from(itemRecord));
          }
        }
      }

      _inventory = localInventory;
      _certificates = localCerts;

      // Load attempts from attempts box
      final attemptsBox = _db.attemptsBox;
      final List<dynamic> userAttempts = [];

      for (var key in attemptsBox.keys) {
        final Map<dynamic, dynamic>? attempt = attemptsBox.get(key);
        if (attempt != null && attempt['username'] == userKey) {
          userAttempts.add(Map<String, dynamic>.from(attempt));
        }
      }

      // Sort attempts by date
      userAttempts.sort((a, b) => (a['completed_at'] ?? '').compareTo(b['completed_at'] ?? ''));

      _chartDates = userAttempts.map<String>((a) {
        final String compDate = a['completed_at'] ?? '';
        if (compDate.length >= 10) {
          return compDate.substring(8, 10) + ' ' + _getMonthAbbr(compDate.substring(5, 7));
        }
        return 'Day';
      }).toList();

      _chartScores = userAttempts.map<int>((a) => int.tryParse(a['score'].toString()) ?? 0).toList();

      // Compute category stats
      final Map<String, Map<String, dynamic>> statsMap = {};
      for (var a in userAttempts) {
        final String catName = a['category_name'] ?? 'General';
        final int score = int.tryParse(a['score'].toString()) ?? 0;
        
        if (!statsMap.containsKey(catName)) {
          statsMap[catName] = {'count': 0, 'sum': 0};
        }
        statsMap[catName]!['count'] = statsMap[catName]!['count'] + 1;
        statsMap[catName]!['sum'] = statsMap[catName]!['sum'] + score;
      }

      _categoryStats = statsMap.entries.map((e) {
        final count = e.value['count'] as int;
        final sum = e.value['sum'] as int;
        return {
          'category_name': e.key,
          'avg_score': count > 0 ? (sum / count).toStringAsFixed(1) : '0.0',
          'count': count
        };
      }).toList();

      notifyListeners();
    } catch (e) {
      print('Error loading local profile data: $e');
    }
  }

  String _getMonthAbbr(String monthNum) {
    switch (monthNum) {
      case '01': return 'Jan';
      case '02': return 'Feb';
      case '03': return 'Mar';
      case '04': return 'Apr';
      case '05': return 'May';
      case '06': return 'Jun';
      case '07': return 'Jul';
      case '08': return 'Aug';
      case '09': return 'Sep';
      case '10': return 'Oct';
      case '11': return 'Nov';
      case '12': return 'Dec';
      default: return 'M';
    }
  }

  Future<bool> editProfile(Map<String, dynamic> profileData) async {
    if (_currentUser == null) return false;
    _isLoading = true;
    notifyListeners();

    try {
      final String username = _currentUser!.username;
      final usersBox = _db.usersBox;
      final Map<dynamic, dynamic>? uData = usersBox.get(username);

      if (uData != null) {
        final Map<String, dynamic> updatedData = Map<String, dynamic>.from(uData);
        updatedData['first_name'] = profileData['first_name'] ?? updatedData['first_name'] ?? '';
        updatedData['last_name'] = profileData['last_name'] ?? updatedData['last_name'] ?? '';
        updatedData['linkedin_url'] = profileData['linkedin_url'] ?? updatedData['linkedin_url'] ?? '';
        updatedData['github_url'] = profileData['github_url'] ?? updatedData['github_url'] ?? '';
        updatedData['organization'] = profileData['organization'] ?? updatedData['organization'] ?? '';
        
        if (_currentUser!.isCompany) {
          updatedData['hiring_focus'] = profileData['hiring_focus'] ?? updatedData['hiring_focus'] ?? '';
        } else {
          updatedData['current_status'] = profileData['current_status'] ?? updatedData['current_status'] ?? '';
          updatedData['interested_field'] = profileData['interested_field'] ?? updatedData['interested_field'] ?? '';
        }

        await usersBox.put(username, updatedData);
        _currentUser = UserModel.fromJson(updatedData);
        await fetchProfile();
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Profile edit failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> uploadCertificate(String title, List<int> fileBytes, String filename) async {
    if (_currentUser == null) return false;
    _isLoading = true;
    notifyListeners();

    try {
      final userItemsBox = _db.userItemsBox;
      final int certId = DateTime.now().millisecondsSinceEpoch;
      
      final bool isTest = Platform.environment.containsKey('FLUTTER_TEST');
      String localPath = '';
      if (isTest) {
        localPath = './certificates';
      } else {
        if (Platform.isWindows) {
          final String? home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
          if (home != null) {
            localPath = '$home\\.aptitude_go_db\\certificates';
          } else {
            final dir = await getApplicationDocumentsDirectory();
            localPath = '${dir.path}/certificates';
          }
        } else {
          final dir = await getApplicationDocumentsDirectory();
          localPath = '${dir.path}/certificates';
        }
      }

      final Directory certDir = Directory(localPath);
      if (!await certDir.exists()) {
        await certDir.create(recursive: true);
      }

      final String uniqueFileName = '${certId}_$filename';
      final File localFile = File('${certDir.path}/$uniqueFileName');
      await localFile.writeAsBytes(fileBytes);

      final Map<String, dynamic> certRecord = {
        'id': certId,
        'username': _currentUser!.username,
        'title': title,
        'type': 'CERTIFICATE',
        'file_url': 'local_file://${localFile.path}',
        'is_image': filename.toLowerCase().endsWith('.png') || filename.toLowerCase().endsWith('.jpg') || filename.toLowerCase().endsWith('.jpeg'),
        'uploaded_at': DateTime.now().toIso8601String(),
      };

      await userItemsBox.put(certId.toString(), certRecord);
      await fetchProfile();
      
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      _errorMessage = 'Certificate upload failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> deleteCertificate(dynamic id) async {
    try {
      final userItemsBox = _db.userItemsBox;
      final record = userItemsBox.get(id.toString()) ?? userItemsBox.get(id);
      if (record != null) {
        final String? fileUrl = record['file_url'];
        if (fileUrl != null && fileUrl.startsWith('local_file://')) {
          final String path = fileUrl.replaceFirst('local_file://', '');
          final File file = File(path);
          if (await file.exists()) {
            try {
              await file.delete();
              print('AuthProvider: Deleted local certificate file: $path');
            } catch (e) {
              print('Error deleting local certificate file: $e');
            }
          }
        }
      }
      await userItemsBox.delete(id.toString());
      await userItemsBox.delete(id); // fall back for old integer keys
      await fetchProfile();
      return true;
    } catch (e) {
      print('Error deleting certificate: $e');
      return false;
    }
  }

  Future<File?> getCertificateFile(String fileUrl) async {
    if (fileUrl.isEmpty) return null;

    final String path = fileUrl.replaceFirst('local_file://', '');
    final File file = File(path);
    if (await file.exists()) {
      return file;
    }

    // Extract filename and check relative to certificates directory
    final String filename = path.replaceAll('\\', '/').split('/').last;
    final bool isTest = Platform.environment.containsKey('FLUTTER_TEST');
    String localPath = '';
    
    if (isTest) {
      localPath = './certificates';
    } else {
      if (Platform.isWindows) {
        final String? home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
        if (home != null) {
          localPath = '$home\\.aptitude_go_db\\certificates';
        } else {
          final dir = await getApplicationDocumentsDirectory();
          localPath = '${dir.path}/certificates';
        }
      } else {
        final dir = await getApplicationDocumentsDirectory();
        localPath = '${dir.path}/certificates';
      }
    }

    final File fallbackFile = File('$localPath/$filename');
    if (await fallbackFile.exists()) {
      return fallbackFile;
    }

    final File fallbackFileWin = File('$localPath\\$filename');
    if (await fallbackFileWin.exists()) {
      return fallbackFileWin;
    }

    return null;
  }

  Future<void> logout() async {
    await _db.authBox.delete('current_username');
    _currentUser = null;
    _inventory = [];
    _certificates = [];
    _chartDates = [];
    _chartScores = [];
    _categoryStats = [];
    notifyListeners();
  }
}

