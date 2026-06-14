import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../widgets/tactile_glass_widgets.dart';

class MalpracticeTerminatedScreen extends StatelessWidget {
  final String title;
  final String reason;

  const MalpracticeTerminatedScreen({
    Key? key,
    required this.title,
    required this.reason,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: EtherealPainter(isDark: isDark),
            ),
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 32.0),
                child: GlassCard(
                  radius: 30,
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: Icon(
                          Icons.gavel_rounded,
                          color: AppConfig.dangerColor,
                          size: 72,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Text(
                        'Test Terminated',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 24,
                          fontWeight: FontWeight.w800,
                          color: AppConfig.dangerColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Your test integrity score dropped to 0 due to multiple policy violations.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          color: isDark ? AppConfig.textLight.withOpacity(0.7) : AppConfig.textDark.withOpacity(0.7),
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppConfig.dangerColor.withOpacity(0.08),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppConfig.dangerColor.withOpacity(0.2),
                            width: 1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Test: $title',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Last Detected Malpractice:',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: AppConfig.dangerColor,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              reason,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: isDark ? AppConfig.textLight.withOpacity(0.9) : AppConfig.textDark.withOpacity(0.9),
                                fontWeight: FontWeight.w500,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      Text(
                        'Important Notice:',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Any answered questions prior to termination have been automatically submitted. Your test log has been locked and flagged in the database for recruiter review.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppConfig.textMuted,
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          height: 1.4,
                        ),
                      ),
                      const SizedBox(height: 32),
                      TactileButton(
                        text: 'Return to Lobby',
                        icon: Icons.exit_to_app_rounded,
                        onPressed: () {
                          Navigator.pop(context); // Close the terminated screen and return to lobby
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
