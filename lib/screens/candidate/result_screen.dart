import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import '../../widgets/question_text_parser.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final practice = Provider.of<PracticeProvider>(context);
    final summary = practice.resultsSummary;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (summary == null) {
      return Scaffold(
        backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
        appBar: AppBar(
          title: Text('Practice Result', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold)),
          automaticallyImplyLeading: false,
          backgroundColor: Colors.transparent,
        ),
        body: Center(
          child: Text(
            'No results available.',
            style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        title: Text(
          'Practice Completed',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        automaticallyImplyLeading: false,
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
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Leveled up banner
                  if (summary.leveledUp) ...[
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 16),
                      decoration: BoxDecoration(
                        gradient: AppConfig.accentGradient,
                        borderRadius: BorderRadius.circular(24),
                        boxShadow: [
                          BoxShadow(
                            color: AppConfig.secondaryColor.withOpacity(0.3),
                            blurRadius: 15,
                            offset: const Offset(0, 6),
                          ),
                        ],
                      ),
                      child: Column(
                        children: [
                          Text(
                            '🎉 LEVEL UP! 🎉',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 26,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.5,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'Congratulations! You reached Level ${summary.newLevel}!',
                            style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                  
                  // Score details card
                  GlassCard(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      children: [
                        Text(
                          '${summary.score} / ${summary.total}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 54,
                            fontWeight: FontWeight.w800,
                            color: AppConfig.primaryColor,
                            letterSpacing: -1,
                          ),
                        ),
                        Text(
                          'Final Score',
                          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textMuted, fontSize: 13),
                        ),
                        const SizedBox(height: 24),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            // Coins Earned
                             Row(
                               children: [
                                 const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 24),
                                 const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '+${summary.coinsEarned}',
                                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: Colors.amber, fontSize: 16),
                                    ),
                                    Text('Coins', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppConfig.textMuted, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                            // XP Earned
                             Row(
                               children: [
                                 const Icon(Icons.bolt_rounded, color: AppConfig.primaryColor, size: 24),
                                 const SizedBox(width: 8),
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '+${summary.expEarned}',
                                      style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: AppConfig.primaryColor, fontSize: 16),
                                    ),
                                    Text('XP', style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppConfig.textMuted, fontWeight: FontWeight.bold)),
                                  ],
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 28),
                  Text(
                    'Review Answers',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  // Individual question review lists
                  ...List.generate(summary.results.length, (index) {
                    final result = summary.results[index];
                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 16),
                      padding: const EdgeInsets.all(18),
                      radius: 30,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: result.isCorrect 
                                      ? Colors.green.withOpacity(0.15) 
                                      : Colors.red.withOpacity(0.15),
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  result.isCorrect ? Icons.check : Icons.close,
                                  color: result.isCorrect ? Colors.green : Colors.red,
                                  size: 16,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(
                                      'Question ${index + 1}:',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.w800, 
                                        fontSize: 14, 
                                        color: AppConfig.primaryColor,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    QuestionTextParser.buildQuestionContent(
                                      result.questionText,
                                      textStyle: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.bold, 
                                        fontSize: 14, 
                                        height: 1.4,
                                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                      ),
                                      maxImageHeight: 150,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          
                          // Answer Details
                          if (result.isCoding) ...[
                            Text(
                              'Your Answer: ${result.userCode.isNotEmpty ? result.userCode : "(Not Attempted)"}',
                              style: TextStyle(
                                fontFamily: 'Courier',
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: result.isCorrect ? Colors.green : (isDark ? AppConfig.textLight : AppConfig.textDark),
                              ),
                            ),
                          ] else ...[
                            Text(
                              'Your Answer: ${result.selectedOptionText ?? "(None selected)"}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                color: result.isCorrect ? Colors.green : Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            if (!result.isCorrect) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Correct Answer: ${result.correctOptionText ?? ""}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 13,
                                  color: Colors.green,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ],
                          
                          const SizedBox(height: 16),
                          
                          // Explanation Box
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: isDark ? Colors.white10 : Colors.black.withOpacity(0.04),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Explanation:',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.bold, 
                                    fontSize: 11, 
                                    color: AppConfig.primaryColor,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                QuestionTextParser.buildQuestionContent(
                                  result.explanation.isNotEmpty ? result.explanation : 'No explanation provided.',
                                  textStyle: GoogleFonts.plusJakartaSans(
                                    fontSize: 12,
                                    height: 1.4,
                                    fontWeight: FontWeight.w500,
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  ),
                                  maxImageHeight: 120,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  
                  const SizedBox(height: 24),
                  TactileButton(
                    text: 'Go to Dashboard',
                    onPressed: () {
                      practice.clearTestSession();
                      Navigator.pop(context);
                    },
                    icon: Icons.dashboard,
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
