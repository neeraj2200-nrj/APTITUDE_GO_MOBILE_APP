import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/practice_provider.dart';
import '../../models/question_model.dart';
import '../../widgets/gradient_button.dart';
import '../../widgets/aptix_floating_widget.dart';
import '../../widgets/question_text_parser.dart';
import 'result_screen.dart';

class TestInterfaceScreen extends StatefulWidget {
  const TestInterfaceScreen({Key? key}) : super(key: key);

  @override
  State<TestInterfaceScreen> createState() => _TestInterfaceScreenState();
}

class _TestInterfaceScreenState extends State<TestInterfaceScreen> {
  Timer? _timer;
  int _timeRemaining = 600; // 10 minutes global test timer
  final Map<int, TextEditingController> _codingControllers = {};

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (var controller in _codingControllers.values) {
      controller.dispose();
    }
    super.dispose();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_timeRemaining > 0) {
        setState(() {
          _timeRemaining--;
        });
      } else {
        _timer?.cancel();
        _autoSubmit();
      }
    });
  }

  void _autoSubmit() {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Time is up! Submitting your test automatically.')),
    );
    _submit();
  }

  void _submit() async {
    _timer?.cancel();
    final practice = Provider.of<PracticeProvider>(context, listen: false);
    
    // Save coding answers from controllers before submitting
    for (int i = 0; i < practice.activeQuestions.length; i++) {
      final q = practice.activeQuestions[i];
      if (q.isCoding && _codingControllers.containsKey(q.id)) {
        practice.saveAnswer(i + 1, codeAnswer: _codingControllers[q.id]!.text);
      }
    }

    final success = await practice.submitTest();
    if (mounted) {
      if (success) {
        // Sync profile state (XP, Level, Coins) immediately in AuthProvider
        Provider.of<AuthProvider>(context, listen: false).fetchProfile();
        
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => const ResultScreen()),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to submit test: ${practice.errorMessage ?? "Unknown error"}')),
        );
      }
    }
  }

  String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final practice = Provider.of<PracticeProvider>(context);
    final questions = practice.activeQuestions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (questions.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final currentIdx = practice.currentQuestionIndex;
    final question = questions[currentIdx];
    final questionNumber = currentIdx + 1;

    // Load or create coding controller
    if (question.isCoding && !_codingControllers.containsKey(question.id)) {
      final savedAnswer = practice.answers[questionNumber]?['code_answer'] ?? '';
      _codingControllers[question.id] = TextEditingController(text: savedAnswer);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(practice.activeCategoryName ?? 'Test Arena', style: const TextStyle(fontFamily: 'Outfit')),
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                title: const Text('Exit Test?', style: TextStyle(fontFamily: 'Outfit')),
                content: const Text(
                  'Are you sure you want to exit? Your progress will be lost and lives will not be refunded.',
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Resume'),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context); // Close dialog
                      Navigator.pop(context); // Exit test screen
                    },
                    child: const Text('Exit', style: TextStyle(color: Colors.red)),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          // Timer display
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            margin: const EdgeInsets.only(right: 16),
            decoration: BoxDecoration(
              color: _timeRemaining < 60 ? Colors.red.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer,
                  size: 16,
                  color: _timeRemaining < 60 ? Colors.red : (isDark ? Colors.white : Colors.black),
                ),
                const SizedBox(width: 4),
                Text(
                  _formatTime(_timeRemaining),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _timeRemaining < 60 ? Colors.red : (isDark ? Colors.white : Colors.black),
                  ),
                ),
              ],
            ),
          )
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Progress indicator bar
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Question $questionNumber of ${questions.length}',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      ),
                      Text(
                        '${((questionNumber / questions.length) * 100).toInt()}% Done',
                        style: const TextStyle(color: AppConfig.primaryColor, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: questionNumber / questions.length,
                      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
                      valueColor: const AlwaysStoppedAnimation<Color>(AppConfig.primaryColor),
                      minHeight: 6,
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Question card
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(20),
                            decoration: AppConfig.glassmorphicBox(isDark: isDark),
                            child: QuestionTextParser.buildQuestionContent(
                              question.text,
                              textStyle: const TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w500),
                            ),
                          ),
                          const SizedBox(height: 24),
                          
                          // Answering Options
                          if (question.isCoding)
                            _buildCodingInterface(question, isDark)
                          else
                            _buildMcqOptions(question, questionNumber, practice, isDark),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Navigation panel
                  Row(
                    children: [
                      if (currentIdx > 0)
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () {
                              // If current is coding, save its text to provider
                              if (question.isCoding) {
                                practice.saveAnswer(questionNumber, codeAnswer: _codingControllers[question.id]!.text);
                              }
                              practice.setQuestionIndex(currentIdx - 1);
                            },
                            style: OutlinedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              side: const BorderSide(color: AppConfig.primaryColor),
                            ),
                            child: const Text('Previous', style: TextStyle(color: AppConfig.primaryColor, fontWeight: FontWeight.bold)),
                          ),
                        ),
                      if (currentIdx > 0) const SizedBox(width: 16),
                      Expanded(
                        child: GradientButton(
                          text: currentIdx == questions.length - 1 ? 'Submit Test' : 'Next',
                          onPressed: () {
                            if (question.isCoding) {
                              practice.saveAnswer(questionNumber, codeAnswer: _codingControllers[question.id]!.text);
                            }
                            if (currentIdx == questions.length - 1) {
                              _submit();
                            } else {
                              practice.setQuestionIndex(currentIdx + 1);
                            }
                          },
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const AptixFloatingWidget(),
        ],
      ),
    );
  }

  Widget _buildMcqOptions(QuestionModel question, int questionNumber, PracticeProvider practice, bool isDark) {
    final savedAnswer = practice.answers[questionNumber]?['selected_option_id'];

    return Column(
      children: question.options.map((opt) {
        bool selected = savedAnswer == opt.id;
        return Container(
          margin: const EdgeInsets.only(bottom: 12),
          decoration: BoxDecoration(
            color: selected ? AppConfig.primaryColor.withOpacity(0.1) : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? AppConfig.primaryColor : Colors.grey.withOpacity(0.3),
              width: 1.5,
            ),
          ),
          child: RadioListTile<int>(
            title: Text(
              opt.text,
              style: TextStyle(
                fontSize: 14,
                color: selected ? AppConfig.primaryColor : (isDark ? Colors.white : Colors.black),
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
            value: opt.id,
            groupValue: savedAnswer,
            onChanged: (val) {
              if (val != null) {
                practice.saveAnswer(questionNumber, selectedOptionId: val);
              }
            },
            activeColor: AppConfig.primaryColor,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCodingInterface(QuestionModel question, bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Write your answer / code:',
          style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _codingControllers[question.id],
          maxLines: 8,
          style: const TextStyle(
            fontFamily: 'Courier',
            fontSize: 13,
          ),
          decoration: InputDecoration(
            hintText: '// Write your code solution here...',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            filled: true,
            fillColor: isDark ? AppConfig.cardDark : Colors.grey[100],
          ),
        ),
      ],
    );
  }
}
