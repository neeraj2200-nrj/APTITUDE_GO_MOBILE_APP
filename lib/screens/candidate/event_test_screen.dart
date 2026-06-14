import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/events_provider.dart';
import '../../providers/admin_provider.dart';
import '../../models/event_model.dart';
import '../../widgets/tactile_glass_widgets.dart';
import '../../widgets/test_integrity_guard.dart';
import 'malpractice_terminated_screen.dart';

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
        backgroundColor: AppConfig.surfaceContainer,
        title: Center(
          child: Text(
            'Test Completed!',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Your Assessment Score:',
              style: GoogleFonts.plusJakartaSans(fontSize: 14, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Text(
              '$score / $totalMarks marks',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 28,
                fontWeight: FontWeight.w800,
                color: AppConfig.primaryColor,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              'Your scorecard has been registered. The hosting company will contact you if you pass the threshold requirements.',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppConfig.textMuted, fontWeight: FontWeight.w500, height: 1.4),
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
              child: Text(
                'Return to Lobby', 
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
              ),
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

  void _handleMalpracticeTerminated(String reason) async {
    _timer?.cancel();
    final provider = Provider.of<EventsProvider>(context, listen: false);
    await provider.submitEventTest(widget.eventId);

    if (mounted) {
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (context) => MalpracticeTerminatedScreen(
            title: widget.title,
            reason: reason,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<EventsProvider>(context);
    final questions = provider.activeEventQuestions;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (questions.isEmpty) {
      return Scaffold(
        backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    final question = questions[_currentIndex];
    final questionNumber = _currentIndex + 1;
    final savedAnswer = provider.eventAnswers[questionNumber];

    final admin = Provider.of<AdminProvider>(context);
    final isMalpracticeControlVisible = admin.antiMalpracticeEnabled;

    return TestIntegrityGuard(
      isSolo: false,
      onTerminated: () {
        _handleMalpracticeTerminated("Test integrity score reached 0 due to multiple violations.");
      },
      builder: (context, integrityScore, integrityState, lastViolation) {
        return PopScope(
          canPop: false,
          child: Scaffold(
            backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
            appBar: AppBar(
              title: Text(
                widget.title, 
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
              ),
              automaticallyImplyLeading: false,
              actions: [
                // Integrity Score display as a badge
                if (isMalpracticeControlVisible) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    margin: const EdgeInsets.symmetric(vertical: 8),
                    decoration: BoxDecoration(
                      color: integrityState == IntegrityState.safe
                          ? Colors.green.withOpacity(0.12)
                          : (integrityState == IntegrityState.warning
                              ? Colors.amber.withOpacity(0.12)
                              : AppConfig.dangerColor.withOpacity(0.15)),
                      borderRadius: BorderRadius.circular(9999),
                      border: Border.all(
                        color: integrityState == IntegrityState.safe
                            ? Colors.green
                            : (integrityState == IntegrityState.warning
                                ? Colors.amber
                                : AppConfig.dangerColor),
                        width: 1,
                      ),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          integrityState == IntegrityState.safe
                              ? Icons.shield_outlined
                              : (integrityState == IntegrityState.warning
                                  ? Icons.warning_amber_rounded
                                  : Icons.gavel_rounded),
                          size: 14,
                          color: integrityState == IntegrityState.safe
                              ? Colors.green
                              : (integrityState == IntegrityState.warning
                                  ? Colors.amber
                                  : AppConfig.dangerColor),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'Integrity: $integrityScore%',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.w800,
                            fontSize: 11,
                            color: integrityState == IntegrityState.safe
                                ? Colors.green
                                : (integrityState == IntegrityState.warning
                                    ? Colors.amber
                                    : AppConfig.dangerColor),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                // Timer display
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
                    // Progress
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Question $questionNumber of ${questions.length}',
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, fontSize: 15, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                        ),
                        Text(
                          'Marks: ${question.marks}',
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
                    
                    // Question card
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            GlassCard(
                              padding: const EdgeInsets.all(20),
                              child: Text(
                                question.text,
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 16, 
                                  height: 1.5, 
                                  fontWeight: FontWeight.w500,
                                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                ),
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
                            child: TactileButton(
                              text: 'Previous',
                              isPrimary: false,
                              onPressed: () {
                                setState(() {
                                  _currentIndex--;
                                });
                              },
                              icon: Icons.navigate_before,
                            ),
                          ),
                        if (_currentIndex > 0) const SizedBox(width: 16),
                        Expanded(
                          child: TactileButton(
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
                            icon: _currentIndex == questions.length - 1 ? Icons.check : Icons.navigate_next,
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
      ),
    );
  },
);
  }

  Widget _buildOptionTile(String optionKey, String text, String? savedAnswer, EventsProvider provider, bool isDark) {
    bool selected = savedAnswer == optionKey;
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
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        leading: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: selected ? AppConfig.primaryColor : (isDark ? Colors.white12 : Colors.black.withOpacity(0.05)),
            shape: BoxShape.circle,
          ),
          child: Center(
            child: Text(
              optionKey,
              style: GoogleFonts.plusJakartaSans(
                color: selected ? Colors.white : (isDark ? AppConfig.textLight : AppConfig.textDark),
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
            ),
          ),
        ),
        title: Text(
          text,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            color: selected ? AppConfig.primaryColor : (isDark ? AppConfig.textLight : AppConfig.textDark),
            fontWeight: selected ? FontWeight.bold : FontWeight.w600,
          ),
        ),
        onTap: () {
          provider.saveEventAnswer(_currentIndex + 1, optionKey);
        },
      ),
    );
  }
}
