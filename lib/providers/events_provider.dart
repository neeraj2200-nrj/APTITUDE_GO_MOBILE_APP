import 'package:flutter/material.dart';
import '../models/event_model.dart';
import '../services/local_db.dart';

class EventsProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();

  List<EventModel> _candidateEvents = [];
  List<EventModel> _recruiterEvents = [];
  List<CandidateInfoModel> _candidatesList = [];
  
  // Event Test Session State
  List<EventQuestionModel> _activeEventQuestions = [];
  Map<int, String> _eventAnswers = {}; // Key: question index (1-based), Value: selected option ('A', 'B', 'C', 'D')
  bool _isLoading = false;
  String? _errorMessage;

  List<EventModel> get candidateEvents => _candidateEvents;
  List<EventModel> get recruiterEvents => _recruiterEvents;
  List<CandidateInfoModel> get candidatesList => _candidatesList;
  List<EventQuestionModel> get activeEventQuestions => _activeEventQuestions;
  Map<int, String> get eventAnswers => _eventAnswers;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> fetchCandidateEvents() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final eventsBox = _db.eventsBox;
      final List<EventModel> list = [];

      for (var key in eventsBox.keys) {
        final Map<dynamic, dynamic>? eventRecord = eventsBox.get(key);
        if (eventRecord != null) {
          final Map<String, dynamic> cleanEvent = Map<String, dynamic>.from(eventRecord);
          
          // Check registration & completion from registrations map
          final Map<dynamic, dynamic> regs = eventRecord['registrations'] as Map? ?? {};
          final Map<dynamic, dynamic>? userReg = regs[currentUsername];

          cleanEvent['registered'] = userReg != null;
          cleanEvent['completed'] = userReg != null && userReg['completed'] == true;
          cleanEvent['score'] = userReg != null ? userReg['score'] : null;

          final now = DateTime.now();
          final start = DateTime.parse(cleanEvent['start_time']);
          final end = DateTime.parse(cleanEvent['end_time']);

          cleanEvent['is_live'] = now.isAfter(start) && now.isBefore(end);
          cleanEvent['is_upcoming'] = now.isBefore(start);

          list.add(EventModel.fromJson(cleanEvent));
        }
      }

      _candidateEvents = list;
    } catch (e) {
      _errorMessage = 'Failed to load candidate events: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> registerForEvent(int eventId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    await Future.delayed(const Duration(milliseconds: 200));

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) return false;

      final eventsBox = _db.eventsBox;
      final Map<dynamic, dynamic>? eventRecord = eventsBox.get(eventId) ?? eventsBox.get(eventId.toString());
      
      if (eventRecord != null) {
        final Map<String, dynamic> updatedEvent = Map<String, dynamic>.from(eventRecord);
        final Map<dynamic, dynamic> regs = Map.from(eventRecord['registrations'] ?? {});
        
        regs[currentUsername] = {
          'registered_at': DateTime.now().toIso8601String(),
          'completed': false,
          'score': null,
          'completed_at': null,
        };

        updatedEvent['registrations'] = regs;
        dynamic actualKey = eventId;
        if (!eventsBox.containsKey(eventId) && eventsBox.containsKey(eventId.toString())) {
          actualKey = eventId.toString();
        }
        await eventsBox.put(actualKey, updatedEvent);
        
        await fetchCandidateEvents();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Registration failed: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> startEventTest(int eventId) async {
    _isLoading = true;
    _activeEventQuestions = [];
    _eventAnswers = {};
    _errorMessage = null;
    notifyListeners();

    try {
      final eventsBox = _db.eventsBox;
      final Map<dynamic, dynamic>? eventRecord = eventsBox.get(eventId) ?? eventsBox.get(eventId.toString());
      
      if (eventRecord != null) {
        final List<dynamic> questionsList = eventRecord['questions'] as List? ?? [];
        _activeEventQuestions = questionsList.map((e) {
          final Map<String, dynamic> q = Map<String, dynamic>.from(e);
          return EventQuestionModel.fromJson(q);
        }).toList();

        _isLoading = false;
        notifyListeners();
        return true;
      } else {
        _errorMessage = 'Event not found';
        _isLoading = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      _errorMessage = 'Failed to start event test: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void saveEventAnswer(int questionIndex, String choice) {
    _eventAnswers[questionIndex] = choice;
    notifyListeners();
  }

  Future<Map<String, dynamic>?> submitEventTest(int eventId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) return null;

      final eventsBox = _db.eventsBox;
      final Map<dynamic, dynamic>? eventRecord = eventsBox.get(eventId) ?? eventsBox.get(eventId.toString());

      if (eventRecord != null) {
        final Map<String, dynamic> updatedEvent = Map<String, dynamic>.from(eventRecord);
        final Map<dynamic, dynamic> regs = Map.from(eventRecord['registrations'] ?? {});
        
        final List<dynamic> questionsList = eventRecord['questions'] as List? ?? [];
        
        int score = 0;
        int totalMarks = 0;

        for (int i = 0; i < questionsList.length; i++) {
          final Map<dynamic, dynamic> qRaw = questionsList[i];
          final int idx = i + 1;
          final int marks = int.tryParse(qRaw['marks'].toString()) ?? 1;
          totalMarks += marks;

          final String userChoice = (_eventAnswers[idx] ?? '').toString().toUpperCase().trim();
          final String correctChoice = (qRaw['correct_option'] ?? '').toString().toUpperCase().trim();

          if (userChoice == correctChoice && userChoice.isNotEmpty) {
            score += marks;
          }
        }

        regs[currentUsername] = {
          'registered_at': regs[currentUsername]?['registered_at'],
          'completed': true,
          'score': score,
          'completed_at': DateTime.now().toIso8601String(),
        };

        updatedEvent['registrations'] = regs;
        dynamic actualKey = eventId;
        if (!eventsBox.containsKey(eventId) && eventsBox.containsKey(eventId.toString())) {
          actualKey = eventId.toString();
        }
        await eventsBox.put(actualKey, updatedEvent);
        
        await fetchCandidateEvents(); // Reload candidate list
        _isLoading = false;
        notifyListeners();

        return {
          'score': score,
          'total_marks': totalMarks,
        };
      }
      return null;
    } catch (e) {
      _errorMessage = 'Event submission failed: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  // Recruiter Dashboard Actions

  Future<void> fetchRecruiterEvents() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'User not authenticated';
        _isLoading = false;
        notifyListeners();
        return;
      }

      final eventsBox = _db.eventsBox;
      final List<EventModel> list = [];

      for (var key in eventsBox.keys) {
        final Map<dynamic, dynamic>? record = eventsBox.get(key);
        if (record != null && record['recruiter'] == currentUsername) {
          final Map<String, dynamic> cleanEvent = Map<String, dynamic>.from(record);
          
          final now = DateTime.now();
          final start = DateTime.parse(cleanEvent['start_time']);
          final end = DateTime.parse(cleanEvent['end_time']);

          cleanEvent['is_live'] = now.isAfter(start) && now.isBefore(end);
          cleanEvent['is_upcoming'] = now.isBefore(start);
          cleanEvent['registered'] = false;
          cleanEvent['completed'] = false;

          list.add(EventModel.fromJson(cleanEvent));
        }
      }

      _recruiterEvents = list;
    } catch (e) {
      _errorMessage = 'Failed to load recruiter events: $e';
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<int?> createEvent(Map<String, dynamic> eventData) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) return null;

      final eventsBox = _db.eventsBox;
      final int eventId = DateTime.now().millisecondsSinceEpoch;

      final Map<String, dynamic> newEvent = {
        'id': eventId,
        'title': eventData['title'],
        'recruiter': currentUsername,
        'category': eventData['category'] ?? 'General',
        'description': eventData['description'] ?? '',
        'start_time': eventData['start_time'],
        'end_time': eventData['end_time'],
        'total_questions': int.tryParse(eventData['total_questions'].toString()) ?? 10,
        'time_limit_seconds': int.tryParse(eventData['time_limit_seconds'].toString()) ?? 600,
        'threshold_type': eventData['threshold_type'] ?? 'TIME',
        'threshold_value': int.tryParse(eventData['threshold_value'].toString()) ?? 0,
        'questions': [],
        'registrations': {},
      };

      await eventsBox.put(eventId.toString(), newEvent);
      await fetchRecruiterEvents();
      
      _isLoading = false;
      notifyListeners();
      return eventId;
    } catch (e) {
      _errorMessage = 'Event creation failed: $e';
      _isLoading = false;
      notifyListeners();
      return null;
    }
  }

  Future<bool> addEventQuestions(int eventId, List<Map<String, dynamic>> questions) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final eventsBox = _db.eventsBox;
      final Map<dynamic, dynamic>? eventRecord = eventsBox.get(eventId) ?? eventsBox.get(eventId.toString());

      if (eventRecord != null) {
        final Map<String, dynamic> updatedEvent = Map<String, dynamic>.from(eventRecord);
        final List<dynamic> existingQuestions = List<dynamic>.from(updatedEvent['questions'] ?? []);
        existingQuestions.addAll(questions);
        
        updatedEvent['questions'] = existingQuestions;
        updatedEvent['total_questions'] = existingQuestions.length;
        
        dynamic actualKey = eventId;
        if (!eventsBox.containsKey(eventId) && eventsBox.containsKey(eventId.toString())) {
          actualKey = eventId.toString();
        }
        await eventsBox.put(actualKey, updatedEvent);
        _isLoading = false;
        notifyListeners();
        return true;
      }
      return false;
    } catch (e) {
      _errorMessage = 'Failed to add questions: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  Future<bool> cancelEvent(int eventId) async {
    try {
      final eventsBox = _db.eventsBox;
      await eventsBox.delete(eventId.toString());
      await eventsBox.delete(eventId);
      await fetchRecruiterEvents();
      return true;
    } catch (e) {
      print('Error cancelling event locally: $e');
    }
    return false;
  }

  Future<List<EventLeaderboardEntry>> fetchEventLeaderboard(int eventId) async {
    try {
      final eventsBox = _db.eventsBox;
      final usersBox = _db.usersBox;
      final Map<dynamic, dynamic>? eventRecord = eventsBox.get(eventId) ?? eventsBox.get(eventId.toString());

      final List<EventLeaderboardEntry> list = [];

      if (eventRecord != null) {
        final Map<dynamic, dynamic> regs = eventRecord['registrations'] as Map? ?? {};
        
        for (var uName in regs.keys) {
          final Map<dynamic, dynamic>? regRecord = regs[uName];
          final Map<dynamic, dynamic>? user = usersBox.get(uName);
          
          if (regRecord != null && regRecord['completed'] == true && user != null) {
            list.add(EventLeaderboardEntry(
              username: user['username'] ?? '',
              email: user['email'] ?? '',
              level: user['level'] ?? 1,
              score: int.tryParse(regRecord['score'].toString()),
              completedAt: regRecord['completed_at'] != null ? DateTime.parse(regRecord['completed_at']) : null,
            ));
          }
        }
      }

      // Sort leaderboard: score descending, then date ascending
      list.sort((a, b) {
        final scoreCompare = (b.score ?? 0).compareTo(a.score ?? 0);
        if (scoreCompare != 0) return scoreCompare;
        return (a.completedAt ?? DateTime.now()).compareTo(b.completedAt ?? DateTime.now());
      });

      return list;
    } catch (e) {
      print('Error fetching leaderboard locally: $e');
    }
    return [];
  }

  Future<void> fetchTalentCandidates() async {
    _isLoading = true;
    notifyListeners();

    try {
      final usersBox = _db.usersBox;
      final List<CandidateInfoModel> list = [];

      for (var key in usersBox.keys) {
        final Map<dynamic, dynamic>? uData = usersBox.get(key);
        if (uData != null) {
          final bool isCompany = uData['is_company'] == true;
          final bool isSuperuser = uData['is_superuser'] == true;
          
          if (!isCompany && !isSuperuser && uData['username'] != 'candidate') {
            final Map<String, dynamic> cleanUser = Map<String, dynamic>.from(uData);
            
            final String uName = cleanUser['username'];
            final userItemsBox = _db.userItemsBox;
            bool hasNameColor = false;
            for (var itemKey in userItemsBox.keys) {
              final Map<dynamic, dynamic>? record = userItemsBox.get(itemKey);
              if (record != null && 
                  record['username'] == uName && 
                  record['item_id'] == 14 && 
                  record['is_equipped'] == true) {
                hasNameColor = true;
                break;
              }
            }
            cleanUser['has_name_color'] = hasNameColor;

            list.add(CandidateInfoModel.fromJson(cleanUser));
          }
        }
      }

      _candidatesList = list;
    } catch (e) {
      print('Error loading talent list: $e');
    }

    _isLoading = false;
    notifyListeners();
  }
}
