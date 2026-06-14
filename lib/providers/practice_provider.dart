import 'dart:math';
import 'package:flutter/material.dart';
import '../models/category_model.dart';
import '../models/question_model.dart';
import '../services/local_db.dart';

class PracticeProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase();

  List<CategoryModel> _generalCategories = [];
  List<CategoryModel> _companyCategories = [];
  List<dynamic> _materials = [];
  bool _isLoading = false;
  String? _errorMessage;

  // Test Session State
  String? _activeCategoryName;
  String? _activeCategorySlug;
  List<QuestionModel> _activeQuestions = [];
  int _currentQuestionIndex = 0;
  Map<int, Map<String, dynamic>> _answers = {}; // Key: 1-based index, Val: {'selected_option_id': id, 'code_answer': text}
  TestResultSummary? _resultsSummary;

  List<CategoryModel> get generalCategories => _generalCategories;
  List<CategoryModel> get companyCategories => _companyCategories;
  List<dynamic> get materials => _materials;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  String? get activeCategoryName => _activeCategoryName;
  String? get activeCategorySlug => _activeCategorySlug;
  List<QuestionModel> get activeQuestions => _activeQuestions;
  int get currentQuestionIndex => _currentQuestionIndex;
  Map<int, Map<String, dynamic>> get answers => _answers;
  TestResultSummary? get resultsSummary => _resultsSummary;

  Future<void> fetchDashboard() async {
    _isLoading = true;
    notifyListeners();

    try {
      final categoriesBox = _db.categoriesBox;
      final List<CategoryModel> genList = [];
      final List<CategoryModel> compList = [];

      final coreSlugs = [
        'general-aptitude', 'logical-reasoning', 'quantitative-aptitude', 
        'verbal-ability', 'computer-fundamentals', 'programming-aptitude', 
        'debugging-and-code-logic', 'cognitive-ability', 'memory-and-attention'
      ];

      for (var key in categoriesBox.keys) {
        final Map<dynamic, dynamic>? catData = categoriesBox.get(key);
        if (catData != null) {
          final Map<String, dynamic> cleanCat = Map<String, dynamic>.from(catData);
          
          // Count questions in this category
          int qCount = 0;
          final questionsBox = _db.questionsBox;
          for (var qKey in questionsBox.keys) {
            final Map<dynamic, dynamic>? qData = questionsBox.get(qKey);
            if (qData != null && qData['category_slug'] == catData['slug']) {
              qCount++;
            }
          }
          
          cleanCat['question_count'] = qCount;
          final model = CategoryModel.fromJson(cleanCat);

          if (coreSlugs.contains(catData['slug'])) {
            genList.add(model);
          } else {
            compList.add(model);
          }
        }
      }

      _generalCategories = genList;
      _companyCategories = compList;
    } catch (e) {
      print('Error loading practice categories locally: $e');
    }

    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchMaterials() async {
    _isLoading = true;
    notifyListeners();

    // Small delay to simulate local fetching
    await Future.delayed(const Duration(milliseconds: 200));

    _materials = [
      {
        'name': '01 Quantitative Aptitude & Numerical Ability',
        'filename': '01_Quantitative_Aptitude_Numerical_Ability_Full_Content.pdf',
        'size': '65.3 KB',
      },
      {
        'name': '02 Logical Reasoning & Analytical Ability',
        'filename': '02_Logical_Reasoning_Analytical_Ability_Full_Content.pdf',
        'size': '64.7 KB',
      },
      {
        'name': '03 Verbal Ability & English Comprehension',
        'filename': '03_Verbal_Ability_English_Comprehension_Full_Content.pdf',
        'size': '54.2 KB',
      },
      {
        'name': '04 Data Interpretation and Analysis',
        'filename': '04_Data_Interpretation_and_Analysis_Full_Content.pdf',
        'size': '52.5 KB',
      },
      {
        'name': '05 Abstract Reasoning & Non-Verbal Reasoning',
        'filename': '05_Abstract_Reasoning_Non-Verbal_Reasoning_Full_Content.pdf',
        'size': '52.1 KB',
      },
      {
        'name': '06 Technical Aptitude (Programming & AI/ML)',
        'filename': '06_Technical_Aptitude_Basic_Programming_and_AIML_Concepts_Full_Content.pdf',
        'size': '58.0 KB',
      },
      {
        'name': 'Core Aptitude Level Questions',
        'filename': 'core_aptitudelevel_questions.pdf',
        'size': '197.2 KB',
      },
      {
        'name': 'HR Interview Guide - Part 1',
        'filename': 'hr_interview_part1.pdf',
        'size': '21.6 MB',
      },
      {
        'name': 'HR Interview Guide - Part 2',
        'filename': 'hr_interview_part2.pdf',
        'size': '21.6 MB',
      },
      {
        'name': 'HR Interview Guide - Part 3',
        'filename': 'hr_interview_part3.pdf',
        'size': '21.6 MB',
      },
      {
        'name': 'HR Interview Guide - Part 4',
        'filename': 'hr_interview_part4.pdf',
        'size': '21.6 MB',
      },
    ];

    _isLoading = false;
    notifyListeners();
  }

  Future<bool> startTest(String slug) async {
    _isLoading = true;
    _errorMessage = null;
    _activeQuestions = [];
    _answers = {};
    _currentQuestionIndex = 0;
    _resultsSummary = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'Session expired. Please log in again.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      final Map<dynamic, dynamic>? userRecord = _db.usersBox.get(currentUsername);
      if (userRecord == null) {
        _errorMessage = 'User profile not found.';
        _isLoading = false;
        notifyListeners();
        return false;
      }
      
      final String? unlimitedUntilStr = userRecord['unlimited_lives_until'];
      bool hasUnlimitedLives = false;
      if (unlimitedUntilStr != null) {
        try {
          final DateTime expiry = DateTime.parse(unlimitedUntilStr);
          if (expiry.isAfter(DateTime.now())) {
            hasUnlimitedLives = true;
          }
        } catch (_) {}
      }

      final int userLives = int.tryParse(userRecord['lives'].toString()) ?? 5;
      if (!hasUnlimitedLives && userLives < 1) {
        _errorMessage = 'No lives remaining.';
        _isLoading = false;
        notifyListeners();
        return false; // No lives remaining
      }

      // Deduct 1 life immediately upon starting the attempt if not unlimited
      final Map<String, dynamic> updatedUser = Map<String, dynamic>.from(userRecord);
      if (!hasUnlimitedLives) {
        updatedUser['lives'] = userLives - 1;
        await _db.usersBox.put(currentUsername, updatedUser);
      }

      final categoriesBox = _db.categoriesBox;
      final Map<dynamic, dynamic>? catRecord = categoriesBox.get(slug);
      if (catRecord == null) {
        _errorMessage = 'Category not found.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      _activeCategoryName = catRecord['name'];
      _activeCategorySlug = catRecord['slug'];

      // Gather questions belonging to this category
      final questionsBox = _db.questionsBox;
      final List<Map<String, dynamic>> catQuestions = [];

      for (var key in questionsBox.keys) {
        final Map<dynamic, dynamic>? qData = questionsBox.get(key);
        if (qData != null && qData['category_slug'] == slug) {
          catQuestions.add(Map<String, dynamic>.from(qData));
        }
      }

      if (catQuestions.isEmpty) {
        _errorMessage = 'No questions found for "$_activeCategoryName".';
        _isLoading = false;
        notifyListeners();
        return false; // No questions in this category
      }

      // Draw up to 10 questions (sample or replicate if insufficient)
      final List<Map<String, dynamic>> testQuestions = [];
      final random = Random();

      if (catQuestions.length >= 10) {
        final List<Map<String, dynamic>> copy = List.from(catQuestions)..shuffle(random);
        testQuestions.addAll(copy.take(10));
      } else {
        testQuestions.addAll(catQuestions);
        while (testQuestions.length < 10) {
          testQuestions.add(catQuestions[random.nextInt(catQuestions.length)]);
        }
        testQuestions.shuffle(random);
      }

      _activeQuestions = [];
      for (int i = 0; i < testQuestions.length; i++) {
        final q = testQuestions[i];
        final cleanQ = Map<String, dynamic>.from(q);
        cleanQ['index'] = i + 1; // 1-based index
        _activeQuestions.add(QuestionModel.fromJson(cleanQ));
      }

      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error starting test: $e');
      _errorMessage = 'Error loading questions: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void saveAnswer(int questionIndex, {int? selectedOptionId, String? codeAnswer}) {
    _answers[questionIndex] = {
      'selected_option_id': selectedOptionId,
      'code_answer': codeAnswer ?? '',
    };
    notifyListeners();
  }

  void setQuestionIndex(int index) {
    if (index >= 0 && index < _activeQuestions.length) {
      _currentQuestionIndex = index;
      notifyListeners();
    }
  }

  Future<bool> submitTest() async {
    if (_activeQuestions.isEmpty) {
      _errorMessage = 'No active test session to submit.';
      return false;
    }
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final currentUsername = _db.authBox.get('current_username');
      if (currentUsername == null) {
        _errorMessage = 'Session expired. Please log in again.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final Map<dynamic, dynamic>? userRecord = _db.usersBox.get(currentUsername);
      if (userRecord == null) {
        _errorMessage = 'User profile not found.';
        _isLoading = false;
        notifyListeners();
        return false;
      }

      final Map<String, dynamic> updatedUser = Map<String, dynamic>.from(userRecord);

      int score = 0;
      final int total = _activeQuestions.length;
      final List<Map<String, dynamic>> resultsDetails = [];

      final questionsBox = _db.questionsBox;

      for (int i = 0; i < _activeQuestions.length; i++) {
        final QuestionModel qModel = _activeQuestions[i];
        final int indexKey = i + 1;
        
        final Map<dynamic, dynamic>? rawQ = questionsBox.get(qModel.id);
        if (rawQ == null) continue;

        final Map<String, dynamic> ansData = _answers[indexKey] ?? {};
        final explanation = rawQ['explanation'] ?? '';

        if (qModel.isCoding) {
          final String codeAns = (ansData['code_answer'] ?? '').toString().trim();
          final bool isCorrect = codeAns.isNotEmpty;
          if (isCorrect) {
            score++;
          }
          resultsDetails.add({
            'question_id': qModel.id,
            'question_text': qModel.text,
            'is_coding': true,
            'user_code': codeAns,
            'is_correct': isCorrect,
            'explanation': explanation,
          });
        } else {
          final int? selectedOptId = ansData['selected_option_id'];
          
          // Find correct option from local question record
          final List<dynamic> optionsRaw = rawQ['options'] as List? ?? [];
          dynamic correctOptRaw;
          dynamic selectedOptRaw;

          for (var opt in optionsRaw) {
            if (opt['is_correct'] == true) {
              correctOptRaw = opt;
            }
            if (opt['id'] == selectedOptId) {
              selectedOptRaw = opt;
            }
          }

          final bool isCorrect = selectedOptRaw != null && selectedOptRaw['is_correct'] == true;
          if (isCorrect) {
            score++;
          }

          resultsDetails.add({
            'question_id': qModel.id,
            'question_text': qModel.text,
            'is_coding': false,
            'user_code': '',
            'selected_option_id': selectedOptId,
            'selected_option_text': selectedOptRaw != null ? selectedOptRaw['text'] : null,
            'correct_option_id': correctOptRaw != null ? correctOptRaw['id'] : null,
            'correct_option_text': correctOptRaw != null ? correctOptRaw['text'] : null,
            'is_correct': isCorrect,
            'explanation': explanation,
          });
        }
      }

      // Compute local rewards
      int coins = score * 10;
      int exp = score * 20;

      final DateTime nowTime = DateTime.now();
      
      // Check if XP Booster is active
      if (updatedUser['xp_booster_until'] != null) {
        try {
          final DateTime xpEnd = DateTime.parse(updatedUser['xp_booster_until'].toString());
          if (xpEnd.isAfter(nowTime)) {
            exp = (exp * 1.5).toInt();
          }
        } catch (_) {}
      }

      // Check if Double Coins Booster is active
      if (updatedUser['coin_booster_until'] != null) {
        try {
          final DateTime coinEnd = DateTime.parse(updatedUser['coin_booster_until'].toString());
          if (coinEnd.isAfter(nowTime)) {
            coins = coins * 2;
          }
        } catch (_) {}
      }

      // Lives are already decremented when starting the test in startTest.
      final int currentLives = int.tryParse(updatedUser['lives'].toString()) ?? 5;

      final int currentCoins = int.tryParse(updatedUser['coins'].toString()) ?? 0;
      final int currentExp = int.tryParse(updatedUser['exp'].toString()) ?? 0;
      final int currentLevel = int.tryParse(updatedUser['level'].toString()) ?? 1;

      final int newCoins = currentCoins + coins;
      final int newExp = currentExp + exp;
      final int newLevel = 1 + (newExp ~/ 100);
      final bool leveledUp = newLevel > currentLevel;

      updatedUser['lives'] = currentLives;
      updatedUser['coins'] = newCoins;
      updatedUser['exp'] = newExp;
      updatedUser['level'] = newLevel;

      // Save user record updates
      await _db.usersBox.put(currentUsername, updatedUser);

      // Save TestAttempt record in Hive
      final int attemptId = DateTime.now().millisecondsSinceEpoch;
      await _db.attemptsBox.put(attemptId.toString(), {
        'id': attemptId,
        'username': currentUsername,
        'category_slug': _activeCategorySlug,
        'category_name': _activeCategoryName,
        'score': score,
        'total_questions': total,
        'coins_earned': coins,
        'exp_earned': exp,
        'completed_at': DateTime.now().toIso8601String(),
      });

      final Map<String, dynamic> summaryPayload = {
        'success': true,
        'score': score,
        'total': total,
        'coins_earned': coins,
        'exp_earned': exp,
        'leveled_up': leveledUp,
        'new_level': newLevel,
        'results': resultsDetails,
      };

      _resultsSummary = TestResultSummary.fromJson(summaryPayload);
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      print('Error submitting test locally: $e');
      _errorMessage = 'Error submitting test: $e';
      _isLoading = false;
      notifyListeners();
      return false;
    }
  }

  void clearTestSession() {
    _activeQuestions = [];
    _answers = {};
    _currentQuestionIndex = 0;
    _resultsSummary = null;
    _activeCategoryName = null;
    _activeCategorySlug = null;
    notifyListeners();
  }
}
