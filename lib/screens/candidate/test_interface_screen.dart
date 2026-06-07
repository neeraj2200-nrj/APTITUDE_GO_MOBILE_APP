import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/practice_provider.dart';
import '../../models/question_model.dart';
import '../../widgets/tactile_glass_widgets.dart';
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
        // Sync profile state immediately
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
      return Scaffold(
        backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
        body: const Center(child: CircularProgressIndicator()),
      );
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
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        title: Text(
          practice.activeCategoryName ?? 'Test Arena',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        leading: IconButton(
          icon: Icon(Icons.close, color: isDark ? AppConfig.textLight : AppConfig.textDark),
          onPressed: () {
            showDialog(
              context: context,
              builder: (context) => AlertDialog(
                backgroundColor: AppConfig.surfaceContainer,
                title: Text(
                  'Exit Test?',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
                ),
                content: Text(
                  'Are you sure you want to exit? Your progress will be lost and lives will not be refunded.',
                  style: GoogleFonts.plusJakartaSans(color: AppConfig.textDark),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Resume', style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted)),
                  ),
                  TextButton(
                    onPressed: () {
                      Navigator.pop(context); // Close dialog
                      Navigator.pop(context); // Exit test screen
                    },
                    child: Text('Exit', style: GoogleFonts.plusJakartaSans(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            );
          },
        ),
        actions: [
          // Timer display as glassmorphic badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            margin: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
            decoration: BoxDecoration(
              color: _timeRemaining < 60
                  ? AppConfig.dangerColor.withOpacity(0.15)
                  : AppConfig.primaryColor.withOpacity(0.12),
              borderRadius: BorderRadius.circular(9999),
              border: Border.all(
                color: _timeRemaining < 60 ? AppConfig.dangerColor : AppConfig.primaryColor,
                width: 1,
              ),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.timer_outlined,
                  size: 16,
                  color: _timeRemaining < 60 ? AppConfig.dangerColor : AppConfig.primaryColor,
                ),
                const SizedBox(width: 6),
                Text(
                  _formatTime(_timeRemaining),
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: _timeRemaining < 60 ? AppConfig.dangerColor : AppConfig.primaryColor,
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
          // Background Painter
          Positioned.fill(
            child: CustomPaint(
              painter: EtherealPainter(isDark: isDark),
            ),
          ),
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
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                      ),
                      Text(
                        '${((questionNumber / questions.length) * 100).toInt()}% Done',
                        style: GoogleFonts.plusJakartaSans(color: AppConfig.primaryColor, fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: questionNumber / questions.length,
                      backgroundColor: isDark ? Colors.white12 : Colors.grey[300],
                      valueColor: const AlwaysStoppedAnimation<Color>(AppConfig.primaryColor),
                      minHeight: 8,
                    ),
                  ),
                  const SizedBox(height: 24),
                  
                  // Question card & Options
                  Expanded(
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          GlassCard(
                            padding: const EdgeInsets.all(20),
                            child: QuestionTextParser.buildQuestionContent(
                              question.text,
                              textStyle: GoogleFonts.plusJakartaSans(
                                fontSize: 16, 
                                height: 1.5, 
                                fontWeight: FontWeight.w500,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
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
                          child: TactileButton(
                            text: 'Previous',
                            isPrimary: false,
                            onPressed: () {
                              if (question.isCoding) {
                                practice.saveAnswer(questionNumber, codeAnswer: _codingControllers[question.id]!.text);
                              }
                              practice.setQuestionIndex(currentIdx - 1);
                            },
                            icon: Icons.navigate_before,
                          ),
                        ),
                      if (currentIdx > 0) const SizedBox(width: 16),
                      Expanded(
                        child: TactileButton(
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
                          icon: currentIdx == questions.length - 1 ? Icons.check : Icons.navigate_next,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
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
            color: selected 
                ? AppConfig.primaryColor.withOpacity(isDark ? 0.2 : 0.08) 
                : (isDark ? const Color(0xFF1B1E30) : Colors.white),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: selected ? AppConfig.primaryColor : Colors.transparent,
              width: 2.0,
            ),
            boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
          ),
          child: RadioListTile<int>(
            title: Text(
              opt.text,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 14,
                color: selected ? AppConfig.primaryColor : (isDark ? AppConfig.textLight : AppConfig.textDark),
                fontWeight: selected ? FontWeight.bold : FontWeight.w600,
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
        Padding(
          padding: const EdgeInsets.only(left: 8.0, bottom: 8.0),
          child: Text(
            'Write your answer / code:',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 14, color: isDark ? AppConfig.textLight : AppConfig.textDark),
          ),
        ),
        Container(
          decoration: AppConfig.neumorphicRecessedDecoration(isDark: isDark, radius: 20),
          child: TextField(
            controller: _codingControllers[question.id],
            maxLines: 10,
            style: TextStyle(
              fontFamily: 'Courier',
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: isDark ? AppConfig.textLight : AppConfig.textDark,
            ),
            decoration: InputDecoration(
              hintText: '// Write your code solution here...',
              hintStyle: GoogleFonts.plusJakartaSans(color: isDark ? Colors.white30 : Colors.black38),
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(20),
                borderSide: const BorderSide(color: AppConfig.primaryColor, width: 1.5),
              ),
              contentPadding: const EdgeInsets.all(20),
            ),
          ),
        ),
      ],
    );
  }
}
