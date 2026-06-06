import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/events_provider.dart';
import '../../models/event_model.dart';
import '../../widgets/gradient_button.dart';

class EventTestScreen extends StatefulWidget {
  final int eventId;
  final String title;

  const EventTestScreen({Key? key, required this.eventId, required this.title}) : super(key: key);

  @override
  State<EventTestScreen> createState() => _EventTestScreenState();
}

class _EventTestScreenState extends State<EventTestScreen> {
  Timer? _timer;
  int _timeRemaining = 600; // Default fallback, loaded dynamically
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    final events = Provider.of<EventsProvider>(context, listen: false);
    
    // Set time remaining based on active event limit
    // Fallback if list empty
    _timeRemaining = events.candidateEvents
        .firstWhere((e) => e.id == widget.eventId, orElse: () => EventModel(
          id: 0, title: '', recruiter: '', category: '', description: '', 
          startTime: DateTime.now(), endTime: DateTime.now(), totalQuestions: 10, 
          timeLimitSeconds: 600, thresholdType: 'TIME', thresholdValue: 0, 
          isLive: true, isUpcoming: false, registered: true, completed: false
        )).timeLimitSeconds;
        
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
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
      const SnackBar(content: Text('Time is up! Submitting your assessment test automatically.')),
    );
    _submit();
  }

  void _submit() async {
    _timer?.cancel();
    final provider = Provider.of<EventsProvider>(context, listen: false);
    final results = await provider.submitEventTest(widget.eventId);
    
    if (mounted) {
      if (results != null) {
        _showResultsDialog(results['score'], results['total_marks']);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.errorMessage ?? 'Submission failed.')),
        );
        Navigator.pop(context); // Fail safely back
      }
    }
  }

  void _showResultsDialog(int score, int totalMarks) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Center(
          child: Text(
            'Test Completed!',
            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Your Assessment Score:',
              style: TextStyle(fontSize: 14, color: AppConfig.textMuted),
            ),
            const SizedBox(height: 12),
            Text(
              '$score / $totalMarks marks',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 28,
                fontWeight: FontWeight.w900,
                color: AppConfig.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Your scorecard has been registered. The hosting company will contact you if you pass the threshold requirements.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11, color: AppConfig.textMuted),
            ),
          ],
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Return to events list
              },
              child: const Text('Return to Lobby', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTime(int seconds) {
    final mins = seconds ~/ 60;
    final secs = seconds % 60;
    return '${mins.toString().padLeft(2, '0')}:${secs.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<EventsProvider>(context);
    final questions = provider.activeEventQuestions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (questions.isEmpty) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final question = questions[_currentIndex];
    final questionNumber = _currentIndex + 1;
    final savedAnswer = provider.eventAnswers[questionNumber];

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title, style: const TextStyle(fontFamily: 'Outfit')),
        automaticallyImplyLeading: false,
        actions: [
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
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Progress
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question $questionNumber of ${questions.length}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
                  Text(
                    'Marks: ${question.marks}',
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
                        child: Text(
                          question.text,
                          style: const TextStyle(fontSize: 16, height: 1.5, fontWeight: FontWeight.w500),
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      // Event MCQ Options (A, B, C, D)
                      _buildOptionTile('A', question.optionA, savedAnswer, provider, isDark),
                      _buildOptionTile('B', question.optionB, savedAnswer, provider, isDark),
                      _buildOptionTile('C', question.optionC, savedAnswer, provider, isDark),
                      _buildOptionTile('D', question.optionD, savedAnswer, provider, isDark),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Buttons
              Row(
                children: [
                  if (_currentIndex > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () {
                          setState(() {
                            _currentIndex--;
                          });
                        },
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                          side: const BorderSide(color: AppConfig.primaryColor),
                        ),
                        child: const Text('Previous', style: TextStyle(color: AppConfig.primaryColor, fontWeight: FontWeight.bold)),
                      ),
                    ),
                  if (_currentIndex > 0) const SizedBox(width: 16),
                  Expanded(
                    child: GradientButton(
                      text: _currentIndex == questions.length - 1 ? 'Submit Assessment' : 'Next',
                      onPressed: () {
                        if (_currentIndex == questions.length - 1) {
                          _submit();
                        } else {
                          setState(() {
                            _currentIndex++;
                          });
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
    );
  }

  Widget _buildOptionTile(String optionKey, String text, String? savedAnswer, EventsProvider provider, bool isDark) {
    bool selected = savedAnswer == optionKey;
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
      child: ListTile(
        leading: Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: selected ? AppConfig.primaryColor : (isDark ? Colors.grey[800] : Colors.grey[300]),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              optionKey,
              style: TextStyle(
                color: selected ? Colors.white : (isDark ? Colors.white : Colors.black),
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ),
        title: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            color: selected ? AppConfig.primaryColor : (isDark ? Colors.white : Colors.black),
            fontWeight: selected ? FontWeight.bold : FontWeight.normal,
          ),
        ),
        onTap: () {
          provider.saveEventAnswer(_currentIndex + 1, optionKey);
        },
      ),
    );
  }
}
