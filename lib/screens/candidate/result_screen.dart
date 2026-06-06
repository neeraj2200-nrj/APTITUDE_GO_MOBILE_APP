import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/gradient_button.dart';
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
        appBar: AppBar(
          title: const Text('Practice Result', style: TextStyle(fontFamily: 'Outfit')),
          automaticallyImplyLeading: false,
        ),
        body: const Center(child: Text('No results available.')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Practice Completed', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        automaticallyImplyLeading: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Leveled up banner
              if (summary.leveledUp) ...[
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
                  decoration: BoxDecoration(
                    gradient: AppConfig.accentGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text(
                        '🎉 LEVEL UP! 🎉',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Congratulations! You reached Level ${summary.newLevel}!',
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],
              
              // Score details card
              Container(
                padding: const EdgeInsets.all(24),
                decoration: AppConfig.glassmorphicBox(isDark: isDark),
                child: Column(
                  children: [
                    Text(
                      '${summary.score} / ${summary.total}',
                      style: const TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        color: AppConfig.primaryColor,
                      ),
                    ),
                    const Text(
                      'Final Score',
                      style: TextStyle(fontWeight: FontWeight.bold, color: AppConfig.textMuted),
                    ),
                    const SizedBox(height: 24),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Coins Earned
                        Row(
                          children: [
                            const Text('💰 ', style: TextStyle(fontSize: 20)),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '+${summary.coinsEarned}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppConfig.accentColor),
                                ),
                                const Text('Coins', style: TextStyle(fontSize: 10, color: AppConfig.textMuted)),
                              ],
                            ),
                          ],
                        ),
                        // XP Earned
                        Row(
                          children: [
                            const Text('⚡ ', style: TextStyle(fontSize: 20)),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  '+${summary.expEarned}',
                                  style: const TextStyle(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                                ),
                                const Text('XP', style: TextStyle(fontSize: 10, color: AppConfig.textMuted)),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 24),
              const Text(
                'Review Answers',
                style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              
              // Individual question review lists
              ...List.generate(summary.results.length, (index) {
                final result = summary.results[index];
                return Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.all(16),
                  decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: result.isCorrect ? Colors.green.withOpacity(0.2) : Colors.red.withOpacity(0.2),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              result.isCorrect ? Icons.check : Icons.close,
                              color: result.isCorrect ? Colors.green : Colors.red,
                              size: 16,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Text(
                                  'Q${index + 1}:',
                                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppConfig.primaryColor),
                                ),
                                const SizedBox(height: 4),
                                QuestionTextParser.buildQuestionContent(
                                  result.questionText,
                                  textStyle: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, height: 1.4),
                                  maxImageHeight: 150,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      
                      // Answer Details
                      if (result.isCoding) ...[
                        Text(
                          'Your Answer: ${result.userCode.isNotEmpty ? result.userCode : "(Not Attempted)"}',
                          style: TextStyle(
                            fontFamily: 'Courier',
                            fontSize: 12,
                            color: result.isCorrect ? Colors.green : (isDark ? Colors.white : Colors.black),
                          ),
                        ),
                      ] else ...[
                        Text(
                          'Your Answer: ${result.selectedOptionText ?? "(None selected)"}',
                          style: TextStyle(
                            fontSize: 13,
                            color: result.isCorrect ? Colors.green : Colors.red,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        if (!result.isCorrect) ...[
                          const SizedBox(height: 4),
                          Text(
                            'Correct Answer: ${result.correctOptionText ?? ""}',
                            style: const TextStyle(
                              fontSize: 13,
                              color: Colors.green,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ],
                      
                      const SizedBox(height: 12),
                      
                      // Explanation Box
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0x0CFFFFFF) : const Color(0x0C000000),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Explanation:',
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11, color: AppConfig.primaryColor),
                            ),
                            const SizedBox(height: 4),
                            QuestionTextParser.buildQuestionContent(
                              result.explanation.isNotEmpty ? result.explanation : 'No explanation provided.',
                              textStyle: TextStyle(
                                fontSize: 12,
                                height: 1.4,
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
              GradientButton(
                text: 'Go to Dashboard',
                onPressed: () {
                  practice.clearTestSession();
                  Navigator.pop(context); // returns to dashboard
                },
              ),
              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }
}
