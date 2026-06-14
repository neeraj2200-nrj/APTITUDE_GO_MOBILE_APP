import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/services.dart' show rootBundle;
import 'package:hive_flutter/hive_flutter.dart';

class LocalDatabase {
  static final LocalDatabase _instance = LocalDatabase._internal();
  factory LocalDatabase() => _instance;
  LocalDatabase._internal();

  // Box references
  late Box _authBox;
  late Box _usersBox;
  late Box _categoriesBox;
  late Box _questionsBox;
  late Box _attemptsBox;
  late Box _storeItemsBox;
  late Box _userItemsBox;
  late Box _conversationsBox;
  late Box _messagesBox;
  late Box _eventsBox;
  late Box _jobsBox;

  Box get authBox => _authBox;
  Box get usersBox => _usersBox;
  Box get categoriesBox => _categoriesBox;
  Box get questionsBox => _questionsBox;
  Box get attemptsBox => _attemptsBox;
  Box get storeItemsBox => _storeItemsBox;
  Box get userItemsBox => _userItemsBox;
  Box get conversationsBox => _conversationsBox;
  Box get messagesBox => _messagesBox;
  Box get eventsBox => _eventsBox;
  Box get jobsBox => _jobsBox;

  Future<void> init() async {
    final bool isTest = !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');
    if (!kIsWeb && Platform.isWindows && !isTest) {
      final String? home = Platform.environment['USERPROFILE'] ?? Platform.environment['HOME'];
      if (home != null) {
        final String dbPath = '$home\\.aptitude_go_db';
        final Directory dir = Directory(dbPath);
        if (!await dir.exists()) {
          await dir.create(recursive: true);
        }
        print('LocalDatabase init: Using custom Windows Hive path: $dbPath');
        Hive.init(dbPath);
      } else {
        print('LocalDatabase init: USERPROFILE/HOME env vars not found. Falling back to initFlutter()');
        await Hive.initFlutter();
      }
    } else {
      await Hive.initFlutter();
    }

    // Open all boxes
    _authBox = await Hive.openBox('auth');
    _usersBox = await Hive.openBox('users');
    _categoriesBox = await Hive.openBox('categories');
    _questionsBox = await Hive.openBox('questions');
    _attemptsBox = await Hive.openBox('attempts');
    _storeItemsBox = await Hive.openBox('store_items');
    _userItemsBox = await Hive.openBox('user_items');
    _conversationsBox = await Hive.openBox('conversations');
    _messagesBox = await Hive.openBox('messages');
    _eventsBox = await Hive.openBox('events');
    _jobsBox = await Hive.openBox('jobs');

    // Seed default data if users box is empty
    print('LocalDatabase init: existing users = ${_usersBox.keys.toList()}');
    print('LocalDatabase init: cached session = ${_authBox.get('current_username')}');

    if (_usersBox.isEmpty) {
      print('LocalDatabase init: users box is empty, seeding default data...');
      await _seedData();
    }    // Ensure all users in local DB have a last_active_at timestamp to avoid "unknown" active time
    for (var key in _usersBox.keys) {
      final uData = _usersBox.get(key);
      if (uData != null && uData['last_active_at'] == null) {
        final Map<String, dynamic> updated = Map<String, dynamic>.from(uData);
        final String usernameLower = (uData['username'] ?? '').toString().toLowerCase();
        if (usernameLower == 'candidate') {
          updated['last_active_at'] = DateTime.now().subtract(const Duration(days: 3)).toIso8601String();
        } else if (usernameLower == 'recruiter') {
          updated['last_active_at'] = DateTime.now().subtract(const Duration(hours: 4)).toIso8601String();
        } else {
          updated['last_active_at'] = DateTime.now().subtract(const Duration(days: 1)).toIso8601String();
        }
        await _usersBox.put(key, updated);
      }
    }
    // Purge old dummy seeded jobs
    await _jobsBox.delete(1);
    await _jobsBox.delete(2);
    await _jobsBox.delete('1');
    await _jobsBox.delete('2');

    // Seed questions from CSV if questions box has very few questions (e.g. fallback or empty)
    print('LocalDatabase init: existing store items count = ${_storeItemsBox.length}');
    if (_storeItemsBox.length < 14) {
      print('LocalDatabase init: seeding/updating store items...');
      await _seedStoreItems();
    }

    print('LocalDatabase init: existing questions count = ${_questionsBox.length}');
    if (_questionsBox.length < 50) {
      print('LocalDatabase init: seeding questions from CSV...');
      await _seedQuestionsFromCsv();
    }
  }

  Future<void> _seedData() async {
    // 1. Seed Default Users
    await _usersBox.put('admin', {
      'id': 1,
      'username': 'admin',
      'email': 'admin@aptitudego.com',
      'email_verified': true,
      'level': 1,
      'exp': 0,
      'coins': 1000,
      'lives': 5,
      'is_company': false,
      'is_superuser': true,
      'current_status': 'Administrator',
      'interested_field': 'System Ops',
      'organization': 'Aptitude GO Team',
      'hiring_focus': '',
      'linkedin_url': '',
      'github_url': '',
      'avatar_url': null,
      'last_active_at': DateTime.now().toIso8601String(),
    });

    await _usersBox.put('recruiter', {
      'id': 2,
      'username': 'recruiter',
      'email': 'recruiter@google.com',
      'email_verified': true,
      'level': 1,
      'exp': 0,
      'coins': 500,
      'lives': 5,
      'is_company': true,
      'is_superuser': false,
      'current_status': 'Recruitment Lead',
      'interested_field': 'Software Engineering',
      'organization': 'Google Inc.',
      'hiring_focus': 'Full Stack, Machine Learning',
      'linkedin_url': 'https://linkedin.com/in/recruiter',
      'github_url': '',
      'avatar_url': null,
      'last_active_at': DateTime.now().subtract(const Duration(hours: 4)).toIso8601String(),
    });

    await _usersBox.put('candidate', {
      'id': 3,
      'username': 'candidate',
      'email': 'candidate@gmail.com',
      'email_verified': true,
      'level': 1,
      'exp': 20,
      'coins': 150,
      'lives': 5,
      'is_company': false,
      'is_superuser': false,
      'current_status': 'Student',
      'interested_field': 'Software Engineering',
      'organization': 'St. Thomas University',
      'hiring_focus': '',
      'linkedin_url': 'https://linkedin.com/in/candidate',
      'github_url': 'https://github.com/candidate',
      'avatar_url': null,
      'last_active_at': DateTime.now().subtract(const Duration(days: 3)).toIso8601String(),
    });

    // 2. Seed Default Categories
    final categories = [
      {
        'id': 1,
        'name': 'General Aptitude',
        'slug': 'general-aptitude',
        'description': 'Basic arithmetic, sequence and series, and general problem solving.',
      },
      {
        'id': 2,
        'name': 'Logical Reasoning',
        'slug': 'logical-reasoning',
        'description': 'Puzzles, pattern matching, syllogisms, and sequence logical analysis.',
      },
      {
        'id': 3,
        'name': 'Quantitative Aptitude',
        'slug': 'quantitative-aptitude',
        'description': 'Speed & distance, compound interest, probability, and algebra.',
      },
      {
        'id': 4,
        'name': 'Verbal Ability',
        'slug': 'verbal-ability',
        'description': 'Sentence correction, vocabulary, synonyms, and comprehension.',
      },
      {
        'id': 5,
        'name': 'Computer Fundamentals',
        'slug': 'computer-fundamentals',
        'description': 'OS concepts, databases, network architecture, and security.',
      },
      {
        'id': 6,
        'name': 'Programming Aptitude',
        'slug': 'programming-aptitude',
        'description': 'Data structures, algorithms complexity, OOPs, and code output.',
      },
      {
        'id': 7,
        'name': 'Debugging & Code Logic',
        'slug': 'debugging-and-code-logic',
        'description': 'Identify syntax errors, logical defects, and optimization opportunities.',
      },
      {
        'id': 8,
        'name': 'Cognitive Ability',
        'slug': 'cognitive-ability',
        'description': 'Attention details, abstract reasoning, and analytical thinking.',
      },
      {
        'id': 9,
        'name': 'Memory & Attention',
        'slug': 'memory-and-attention',
        'description': 'Test your recall speed, focus accuracy, and memory retention.',
      },
    ];

    for (var cat in categories) {
      await _categoriesBox.put(cat['slug'], cat);
    }

    // 4. Seed Store Items
    await _seedStoreItems();

    // 5. Seed default Chat / Conversation for candidate & recruiter
    await _conversationsBox.put(1, {
      'id': 1,
      'participants': ['candidate', 'recruiter'],
      'updated_at': DateTime.now().toIso8601String(),
    });

    await _messagesBox.put(1001, {
      'id': 1001,
      'conversation_id': 1,
      'sender': 'recruiter',
      'content': 'Hello Candidate! We reviewed your profile stats on Aptitude GO and would love to chat about software engineer internships.',
      'timestamp': DateTime.now().subtract(const Duration(hours: 1)).toIso8601String(),
      'is_read': false,
    });
  }

  List<String> parseCsvRow(String row) {
    List<String> fields = [];
    StringBuffer currentField = StringBuffer();
    bool inQuotes = false;
    for (int i = 0; i < row.length; i++) {
      int code = row.codeUnitAt(i);
      if (code == 34) { // double quote "
        if (i + 1 < row.length && row.codeUnitAt(i + 1) == 34) {
          currentField.write('"');
          i++; // skip next quote
        } else {
          inQuotes = !inQuotes;
        }
      } else if (code == 59 && !inQuotes) { // semicolon ;
        fields.add(currentField.toString().trim());
        currentField.clear();
      } else {
        currentField.write(String.fromCharCode(code));
      }
    }
    fields.add(currentField.toString().trim());
    return fields;
  }

  Future<void> _seedQuestionsFromCsv() async {
    final Map<String, String> csvFiles = {
      'general-aptitude': 'assets/question_bank/clean_general_aptitude_dataset.csv',
      'cognitive-ability': 'assets/question_bank/cognitive_ability.csv',
      'computer-fundamentals': 'assets/question_bank/computer_fundamentals.csv',
      'debugging-and-code-logic': 'assets/question_bank/debugging_and_code_logic.csv',
      'logical-reasoning': 'assets/question_bank/logical_reasoning.csv',
      'memory-and-attention': 'assets/question_bank/memory_and_attention.csv',
      'programming-aptitude': 'assets/question_bank/programming_aptitude.csv',
      'quantitative-aptitude': 'assets/question_bank/quantitative_aptitude.csv',
      'verbal-ability': 'assets/question_bank/verbal_ability.csv',
    };

    int globalQuestionId = 1000;

    for (var entry in csvFiles.entries) {
      final slug = entry.key;
      final path = entry.value;
      try {
        final String csvData = await rootBundle.loadString(path);
        final List<String> lines = csvData.split('\n')
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .toList();
        
        if (lines.length <= 1) continue;
        
        for (int i = 1; i < lines.length; i++) {
          final List<String> fields = parseCsvRow(lines[i]);
          if (fields.length < 6) continue;
          
          final String questionText = fields[0];
          final String optA = fields[1];
          final String optB = fields[2];
          final String optC = fields[3];
          final String optD = fields[4];
          
          final String rawAnswer = fields[5].trim();
          final String correctLetter = rawAnswer.isNotEmpty ? rawAnswer.substring(0, 1).toUpperCase() : '';
          
          if (questionText.isEmpty) continue;
          
          final List<Map<String, dynamic>> options = [
            {'id': 1, 'text': optA, 'is_correct': correctLetter == 'A'},
            {'id': 2, 'text': optB, 'is_correct': correctLetter == 'B'},
            {'id': 3, 'text': optC, 'is_correct': correctLetter == 'C'},
            {'id': 4, 'text': optD, 'is_correct': correctLetter == 'D'},
          ];
          
          globalQuestionId++;
          
          final bool isCoding = (slug == 'programming-aptitude' && optA.isEmpty && optB.isEmpty && optC.isEmpty && optD.isEmpty) ||
              questionText.toLowerCase().contains('write a function') ||
              questionText.toLowerCase().contains('write a code') ||
              questionText.toLowerCase().contains('implement a');
              
          await _questionsBox.put(globalQuestionId, {
            'id': globalQuestionId,
            'category_slug': slug,
            'text': questionText,
            'question_type': isCoding ? 'CODING' : 'MCQ',
            'difficulty': 'MEDIUM',
            'time_limit': isCoding ? 300 : 60,
            'explanation': 'Explanation: The correct answer is option $correctLetter.',
            'is_coding': isCoding,
            'options': isCoding ? [] : options,
          });
        }
      } catch (e) {
        print('Error seeding category $slug from $path: $e');
      }
    }

    if (_questionsBox.length < 50) {
      final fallbackQuestions = [
        {
          'id': 101,
          'category_slug': 'general-aptitude',
          'text': 'A train traveling at 60 km/h crosses a pole in 9 seconds. What is the length of the train?',
          'question_type': 'MCQ',
          'difficulty': 'EASY',
          'time_limit': 60,
          'explanation': 'Speed = 60 * (5/18) m/s = 50/3 m/s. Length = Speed * Time = (50/3) * 9 = 150 meters.',
          'is_coding': false,
          'options': [
            {'id': 1, 'text': '120 meters'},
            {'id': 2, 'text': '150 meters', 'is_correct': true},
            {'id': 3, 'text': '180 meters'},
            {'id': 4, 'text': '324 meters'},
          ],
        },
        {
          'id': 201,
          'category_slug': 'logical-reasoning',
          'text': 'Pointing to a photograph, a man said, "I have no brother or sister but that man\'s father is my father\'s son." Whose photograph was it?',
          'question_type': 'MCQ',
          'difficulty': 'MEDIUM',
          'time_limit': 60,
          'explanation': 'Since he has no brother or sister, "my father\'s son" is himself. So, the photograph is of his own son.',
          'is_coding': false,
          'options': [
            {'id': 9, 'text': 'His own photo'},
            {'id': 10, 'text': 'His son\'s photo', 'is_correct': true},
            {'id': 11, 'text': 'His father\'s photo'},
            {'id': 12, 'text': 'His nephew\'s photo'},
          ],
        },
        {
          'id': 301,
          'category_slug': 'quantitative-aptitude',
          'text': 'If 20% of a = b, then b% of 20 is the same as:',
          'question_type': 'MCQ',
          'difficulty': 'MEDIUM',
          'time_limit': 60,
          'explanation': '20% of a = b => 0.2a = b. b% of 20 = (b/100) * 20 = 0.2b = 0.2 * 0.2a = 0.04a = 4% of a.',
          'is_coding': false,
          'options': [
            {'id': 13, 'text': '4% of a', 'is_correct': true},
            {'id': 14, 'text': '5% of a'},
            {'id': 15, 'text': '20% of a'},
            {'id': 16, 'text': 'None of these'},
          ],
        },
        {
          'id': 401,
          'category_slug': 'verbal-ability',
          'text': 'Find the synonym of the word: "ABANDON"',
          'question_type': 'MCQ',
          'difficulty': 'EASY',
          'time_limit': 60,
          'explanation': 'To abandon means to leave or give up completely, which is synonymous with "Forsake".',
          'is_coding': false,
          'options': [
            {'id': 17, 'text': 'Keep'},
            {'id': 18, 'text': 'Forsake', 'is_correct': true},
            {'id': 19, 'text': 'Cherish'},
            {'id': 20, 'text': 'Adopt'},
          ],
        },
        {
          'id': 501,
          'category_slug': 'computer-fundamentals',
          'text': 'Which of the following is the brain of any computer system?',
          'question_type': 'MCQ',
          'difficulty': 'EASY',
          'time_limit': 60,
          'explanation': 'The Central Processing Unit (CPU) is known as the brain of the computer.',
          'is_coding': false,
          'options': [
            {'id': 21, 'text': 'Alu'},
            {'id': 22, 'text': 'Memory'},
            {'id': 23, 'text': 'CPU', 'is_correct': true},
            {'id': 24, 'text': 'Control Unit'},
          ],
        },
        {
          'id': 601,
          'category_slug': 'programming-aptitude',
          'text': 'What is the output of the following pseudocode?\n\nx = 5\ny = 10\nx = x + y\ny = x - y\nprint(y)',
          'question_type': 'MCQ',
          'difficulty': 'MEDIUM',
          'time_limit': 60,
          'explanation': 'x = 5+10 = 15. y = 15-10 = 5. So y prints 5.',
          'is_coding': false,
          'options': [
            {'id': 25, 'text': '5', 'is_correct': true},
            {'id': 26, 'text': '10'},
            {'id': 27, 'text': '15'},
            {'id': 28, 'text': 'Error'},
          ],
        },
        {
          'id': 701,
          'category_slug': 'debugging-and-code-logic',
          'text': 'Find the syntax error in this Python snippet:\n\ndef greet(name)\n    print("Hello " + name)',
          'question_type': 'MCQ',
          'difficulty': 'EASY',
          'time_limit': 60,
          'explanation': 'The function definition in Python requires a colon (:) at the end: def greet(name):',
          'is_coding': false,
          'options': [
            {'id': 29, 'text': 'Missing brackets'},
            {'id': 30, 'text': 'Missing colon at the end of def line', 'is_correct': true},
            {'id': 31, 'text': 'Wrong print indentation'},
            {'id': 32, 'text': 'No error'},
          ],
        },
        {
          'id': 801,
          'category_slug': 'cognitive-ability',
          'text': 'If a doctor gives you 3 pills and tells you to take one every half hour, how long will they last?',
          'question_type': 'MCQ',
          'difficulty': 'MEDIUM',
          'time_limit': 60,
          'explanation': 'You take the first pill at 0 mins, second at 30 mins, and third at 60 mins (1 hour total).',
          'is_coding': false,
          'options': [
            {'id': 33, 'text': '30 minutes'},
            {'id': 34, 'text': '1 hour', 'is_correct': true},
            {'id': 35, 'text': '1.5 hours'},
            {'id': 36, 'text': '2 hours'},
          ],
        },
        {
          'id': 901,
          'category_slug': 'memory-and-attention',
          'text': 'Identify the correct sequence matching: A=1, B=2, C=3. What is CAB?',
          'question_type': 'MCQ',
          'difficulty': 'EASY',
          'time_limit': 60,
          'explanation': 'C=3, A=1, B=2. So CAB is 312.',
          'is_coding': false,
          'options': [
            {'id': 37, 'text': '123'},
            {'id': 38, 'text': '321'},
            {'id': 39, 'text': '312', 'is_correct': true},
            {'id': 40, 'text': '213'},
          ],
        },
      ];
      for (var q in fallbackQuestions) {
        await _questionsBox.put(q['id'], q);
      }
    }
  }

  Future<void> _seedStoreItems() async {
    final storeItems = [
      {
        'id': 1,
        'name': 'Refill Lives',
        'description': 'Instantly restores your lives to the maximum of 5.',
        'cost': 50,
        'item_type': 'LIFE_REFILL',
        'image_url': null,
        'min_level_required': 1,
      },
      {
        'id': 2,
        'name': 'Golden Profile Frame',
        'description': 'Show off your skills with a premium golden border on your avatar.',
        'cost': 100,
        'item_type': 'FRAME',
        'image_url': null,
        'min_level_required': 2,
      },
      {
        'id': 3,
        'name': 'Purple Neon Badge',
        'description': 'Earn a special purple glow on your dashboard widgets.',
        'cost': 150,
        'item_type': 'BADGE',
        'image_url': null,
        'min_level_required': 3,
      },
      {
        'id': 4,
        'name': 'XP Booster Card',
        'description': 'Stored in inventory. Candidate can activate it manually. Grants +50% XP earned from practice sessions for 1 hour.',
        'cost': 120,
        'item_type': 'XP_BOOST',
        'image_url': null,
        'min_level_required': 3,
      },
      {
        'id': 5,
        'name': 'Double Coins Booster',
        'description': 'Stored in inventory. Grants 2x coins from completed practice tests for 1 hour.',
        'cost': 150,
        'item_type': 'COIN_BOOST',
        'image_url': null,
        'min_level_required': 4,
      },
      {
        'id': 6,
        'name': 'Streak Shield',
        'description': 'Stored in inventory. Automatically prevents loss of one daily streak if candidate misses a day.',
        'cost': 100,
        'item_type': 'STREAK_SHIELD',
        'image_url': null,
        'min_level_required': 3,
      },
      {
        'id': 7,
        'name': 'Platinum Profile Frame',
        'description': 'Premium animated platinum border around avatar.',
        'cost': 250,
        'item_type': 'FRAME',
        'image_url': null,
        'min_level_required': 5,
      },
      {
        'id': 8,
        'name': 'Cyber Blue Badge',
        'description': 'Displays futuristic blue glow around dashboard stats card.',
        'cost': 220,
        'item_type': 'BADGE',
        'image_url': null,
        'min_level_required': 4,
      },
      {
        'id': 9,
        'name': 'Fire Aura',
        'description': 'Animated flame effect behind profile avatar.',
        'cost': 300,
        'item_type': 'AURA',
        'image_url': null,
        'min_level_required': 6,
      },
      {
        'id': 10,
        'name': 'Ice Aura',
        'description': 'Frost and snow particle effect behind profile avatar.',
        'cost': 300,
        'item_type': 'AURA',
        'image_url': null,
        'min_level_required': 6,
      },
      {
        'id': 11,
        'name': 'Lucky Wheel Ticket',
        'description': 'Consumable. Grants one extra weekly spin.',
        'cost': 200,
        'item_type': 'WHEEL_TICKET',
        'image_url': null,
        'min_level_required': 4,
      },
      {
        'id': 12,
        'name': 'Test Theme Pack – Dark Neon',
        'description': 'Changes aptitude test UI colors and dashboard appearance.',
        'cost': 180,
        'item_type': 'THEME',
        'image_url': null,
        'min_level_required': 3,
      },
      {
        'id': 13,
        'name': 'Victory Emote Pack',
        'description': 'Unlocks celebratory animations shown after achievements.',
        'cost': 100,
        'item_type': 'EMOTE',
        'image_url': null,
        'min_level_required': 2,
      },
      {
        'id': 14,
        'name': 'Name Color Pack',
        'description': 'Allows colored username display in leaderboards.',
        'cost': 150,
        'item_type': 'NAME_STYLE',
        'image_url': null,
        'min_level_required': 3,
      },
    ];

    for (var item in storeItems) {
      await _storeItemsBox.put(item['id'], item);
    }
  }
}
