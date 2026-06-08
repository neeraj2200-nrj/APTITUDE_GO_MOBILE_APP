import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'onboarding_screens.dart';

class RoleSelectionScreen extends StatefulWidget {
  const RoleSelectionScreen({Key? key}) : super(key: key);

  @override
  State<RoleSelectionScreen> createState() => _RoleSelectionScreenState();
}

class _RoleSelectionScreenState extends State<RoleSelectionScreen> {
  bool _isCompany = false;

  void _next() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OnboardingScreen(isCompany: _isCompany),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return EtherealBackground(
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                  onPressed: () => Navigator.pop(context),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      'Select Your Path',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 48), // Balancing back button
              ],
            ),
            const SizedBox(height: 24),
            Text(
              'Tell us how you plan to use Aptitude GO',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Choose a role to customize your platform experience',
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                color: AppConfig.textMuted,
                fontSize: 14,
              ),
            ),
            const SizedBox(height: 24),
            
            // Option 1: Candidate
            GestureDetector(
              onTap: () => setState(() => _isCompany = false),
              child: Container(
                decoration: BoxDecoration(
                  color: !_isCompany 
                      ? AppConfig.primaryColor.withOpacity(isDark ? 0.2 : 0.08) 
                      : (isDark ? const Color(0xFF1B1E30) : Colors.white),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: !_isCompany ? AppConfig.primaryColor : Colors.transparent,
                    width: 2.5,
                  ),
                  boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppConfig.primaryColor.withOpacity(0.1),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.school_rounded,
                        color: AppConfig.primaryColor,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Candidate / Student',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Practice aptitude, solve coding questions, complete events, earn rewards, and catch the eye of top recruiters!',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : Colors.black87,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Option 2: Recruiter
            GestureDetector(
              onTap: () => setState(() => _isCompany = true),
              child: Container(
                decoration: BoxDecoration(
                  color: _isCompany 
                      ? AppConfig.primaryColor.withOpacity(isDark ? 0.2 : 0.08) 
                      : (isDark ? const Color(0xFF1B1E30) : Colors.white),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: _isCompany ? AppConfig.primaryColor : Colors.transparent,
                    width: 2.5,
                  ),
                  boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
                ),
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppConfig.primaryColor.withOpacity(0.1),
                      ),
                      alignment: Alignment.center,
                      child: const Icon(
                        Icons.business_rounded,
                        color: AppConfig.primaryColor,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Recruiter / Company',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Create customized selection events, add practice banks, view student metrics, and message top-tier talent directly!',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 13,
                        color: isDark ? Colors.white60 : Colors.black87,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            
            TactileButton(
              text: 'Continue',
              onPressed: _next,
              icon: Icons.navigate_next,
            ),
          ],
        ),
      ),
    );
  }
}
