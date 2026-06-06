import 'package:flutter/material.dart';
import '../../config.dart';
import '../../widgets/gradient_button.dart';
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Select Your Role', style: TextStyle(fontFamily: 'Outfit')),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Tell us how you plan to use Aptitude GO',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Choose a role to customize your platform experience',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppConfig.textMuted),
              ),
              const SizedBox(height: 40),
              
              // Option 1: Candidate
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isCompany = false),
                  child: Container(
                    decoration: BoxDecoration(
                      color: !_isCompany 
                          ? AppConfig.primaryColor.withOpacity(0.1) 
                          : (isDark ? AppConfig.cardDark : Colors.white),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: !_isCompany ? AppConfig.primaryColor : Colors.grey.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          '🎓',
                          style: TextStyle(fontSize: 48),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Candidate / Student',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Practice aptitude, solve coding questions, complete events, earn rewards, and catch the eye of top recruiters!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              
              // Option 2: Recruiter
              Expanded(
                child: GestureDetector(
                  onTap: () => setState(() => _isCompany = true),
                  child: Container(
                    decoration: BoxDecoration(
                      color: _isCompany 
                          ? AppConfig.primaryColor.withOpacity(0.1) 
                          : (isDark ? AppConfig.cardDark : Colors.white),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: _isCompany ? AppConfig.primaryColor : Colors.grey.withOpacity(0.3),
                        width: 2,
                      ),
                    ),
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text(
                          '🏢',
                          style: TextStyle(fontSize: 48),
                        ),
                        const SizedBox(height: 16),
                        const Text(
                          'Recruiter / Company',
                          style: TextStyle(
                            fontFamily: 'Outfit',
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Create customized selection events, add practice banks, view student metrics, and message top-tier talent directly!',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),
              
              GradientButton(
                text: 'Continue',
                onPressed: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
