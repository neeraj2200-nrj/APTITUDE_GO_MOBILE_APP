import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'otp_verification_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final bool isCompany;

  const OnboardingScreen({Key? key, required this.isCompany}) : super(key: key);

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentStep = 0;
  final _formKey = GlobalKey<FormState>();

  // Candidate data
  String _selectedStatus = 'Student';
  String _selectedInterest = 'Software Engineering';
  final List<String> _statuses = ['Student', 'Job Seeker', 'Working Professional', 'Other'];
  final List<String> _interests = [
    'Software Engineering',
    'Management / MBA',
    'Civil Services & Govt',
    'Banking & Finance',
    'General Aptitude'
  ];

  // Recruiter data
  final _hiringFocusController = TextEditingController();

  // Registration credentials
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _organizationController = TextEditingController();

  @override
  void dispose() {
    _hiringFocusController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _organizationController.dispose();
    super.dispose();
  }

  void _nextStep() {
    int maxSteps = widget.isCompany ? 1 : 2;
    if (_currentStep < maxSteps) {
      if (_currentStep == 0 && widget.isCompany) {
        if (!_formKey.currentState!.validate()) return;
      }
      setState(() {
        _currentStep++;
      });
    } else {
      _register();
    }
  }

  void _prevStep() {
    if (_currentStep > 0) {
      setState(() {
        _currentStep--;
      });
    } else {
      Navigator.pop(context);
    }
  }

  void _register() async {
    if (!_formKey.currentState!.validate()) return;

    if (_passwordController.text != _confirmPasswordController.text) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppConfig.surfaceContainer,
            title: Text(
              'Validation Error',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
            ),
            content: Text(
              'Passwords do not match. Please verify your entries.',
              style: GoogleFonts.plusJakartaSans(color: AppConfig.textDark),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'OK',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                ),
              ),
            ],
          ),
        );
      }
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    // Check if credentials are unique locally
    final isUnique = authProvider.checkCredentialsUnique(
      _fullNameController.text.trim(),
      _emailController.text.trim(),
    );

    if (!isUnique) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppConfig.surfaceContainer,
            title: Text(
              'Registration Failed',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
            ),
            content: Text(
              authProvider.errorMessage ?? 'Name or email already exists.',
              style: GoogleFonts.plusJakartaSans(color: AppConfig.textDark),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'OK',
                  style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                ),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Go to verification screen
    if (mounted) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => OtpVerificationScreen(
            username: _fullNameController.text.trim(),
            email: _emailController.text.trim(),
            password: _passwordController.text,
            isCompany: widget.isCompany,
            onboardingStatus: widget.isCompany ? '' : _selectedStatus,
            onboardingInterest: widget.isCompany ? '' : _selectedInterest,
            hiringFocus: widget.isCompany ? _hiringFocusController.text.trim() : '',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    int maxSteps = widget.isCompany ? 1 : 2;

    return EtherealBackground(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Top Nav
            Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                  onPressed: _prevStep,
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      widget.isCompany ? 'Recruiter Onboarding' : 'Candidate Onboarding',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
            const SizedBox(height: 16),
            
            // Step indicator
            _buildStepIndicator(),
            const SizedBox(height: 24),
            
            // Step content inside glass panel
            Expanded(
              child: GlassCard(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: _buildStepContent(isDark),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            
            // Bottom Action buttons
            Row(
              children: [
                if (_currentStep > 0)
                  Expanded(
                    child: TactileButton(
                      text: 'Back',
                      isPrimary: false,
                      onPressed: _prevStep,
                      icon: Icons.navigate_before,
                    ),
                  ),
                if (_currentStep > 0) const SizedBox(width: 16),
                Expanded(
                  child: Consumer<AuthProvider>(
                    builder: (context, auth, child) {
                      return TactileButton(
                        text: _currentStep == maxSteps ? 'Register' : 'Next',
                        isLoading: auth.isLoading,
                        onPressed: _nextStep,
                        icon: _currentStep == maxSteps ? Icons.person_add : Icons.navigate_next,
                      );
                    },
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStepIndicator() {
    int totalSteps = widget.isCompany ? 2 : 3;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        bool isActive = index <= _currentStep;
        return Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: isActive ? AppConfig.primaryGradient : null,
                color: isActive ? null : (isDark ? const Color(0xFF1B1E30) : const Color(0xFFECEEF4)),
                shape: BoxShape.circle,
                boxShadow: isActive
                    ? [
                        BoxShadow(
                          color: AppConfig.primaryColor.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        )
                      ]
                    : null,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: GoogleFonts.plusJakartaSans(
                    color: isActive ? Colors.white : AppConfig.textMuted,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ),
            ),
            if (index < totalSteps - 1)
              Container(
                width: 48,
                height: 4,
                decoration: BoxDecoration(
                  color: index < _currentStep 
                      ? AppConfig.primaryColor 
                      : (isDark ? const Color(0xFF1B1E30) : const Color(0xFFECEEF4)),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
          ],
        );
      }),
    );
  }

  Widget _buildStepContent(bool isDark) {
    if (widget.isCompany) {
      if (_currentStep == 0) {
        return _buildRecruiterStep1(isDark);
      } else {
        return _buildRegisterStep(isDark);
      }
    } else {
      if (_currentStep == 0) {
        return _buildCandidateStep1(isDark);
      } else if (_currentStep == 1) {
        return _buildCandidateStep2(isDark);
      } else {
        return _buildRegisterStep(isDark);
      }
    }
  }

  // CANDIDATE STEP 1: STATUS
  Widget _buildCandidateStep1(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'What is your current status?',
          style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        const SizedBox(height: 6),
        Text(
          'Select the status that matches you best', 
          style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 24),
        ..._statuses.map((status) {
          bool selected = _selectedStatus == status;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: selected 
                  ? AppConfig.primaryColor.withOpacity(isDark ? 0.2 : 0.08) 
                  : (isDark ? const Color(0xFF1B1E30) : Colors.white),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppConfig.primaryColor : Colors.transparent,
                width: 2,
              ),
              boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
            ),
            child: RadioListTile<String>(
              title: Text(
                status, 
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                )
              ),
              value: status,
              groupValue: _selectedStatus,
              onChanged: (val) {
                if (val != null) setState(() => _selectedStatus = val);
              },
              activeColor: AppConfig.primaryColor,
            ),
          );
        }).toList(),
      ],
    );
  }

  // CANDIDATE STEP 2: INTERESTS
  Widget _buildCandidateStep2(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'What is your field of interest?',
          style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        const SizedBox(height: 6),
        Text(
          'This helps us prioritize questions tailored to your field', 
          style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 24),
        ..._interests.map((interest) {
          bool selected = _selectedInterest == interest;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: selected 
                  ? AppConfig.primaryColor.withOpacity(isDark ? 0.2 : 0.08) 
                  : (isDark ? const Color(0xFF1B1E30) : Colors.white),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? AppConfig.primaryColor : Colors.transparent,
                width: 2,
              ),
              boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
            ),
            child: RadioListTile<String>(
              title: Text(
                interest, 
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                )
              ),
              value: interest,
              groupValue: _selectedInterest,
              onChanged: (val) {
                if (val != null) setState(() => _selectedInterest = val);
              },
              activeColor: AppConfig.primaryColor,
            ),
          );
        }).toList(),
      ],
    );
  }

  // RECRUITER STEP 1: HIRING FOCUS
  Widget _buildRecruiterStep1(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'What is your hiring focus?',
          style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        const SizedBox(height: 6),
        Text(
          'Enter domains you focus on hiring (e.g. Full Stack, Data Science, MBA Finance)', 
          style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 24),
        TactileInput(
          labelText: 'Hiring Focus',
          hintText: 'e.g. IT Software, Finance',
          prefixIcon: Icons.work_outline,
          controller: _hiringFocusController,
          validator: (val) {
            if (val == null || val.isEmpty) {
              return 'Please enter your hiring focus';
            }
            return null;
          },
        ),
      ],
    );
  }

  // FINAL STEP: REGISTER CREDENTIALS
  Widget _buildRegisterStep(bool isDark) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'Create Your Credentials',
          style: GoogleFonts.plusJakartaSans(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        const SizedBox(height: 6),
        Text(
          'Fill in the final details to set up your profile', 
          style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13),
        ),
        const SizedBox(height: 24),
        
        TactileInput(
          labelText: 'Full Name',
          hintText: 'John Doe',
          prefixIcon: Icons.person_outline,
          controller: _fullNameController,
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Please enter your full name';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        
        TactileInput(
          labelText: 'Email Address',
          hintText: 'john.doe@example.com',
          prefixIcon: Icons.email_outlined,
          keyboardType: TextInputType.emailAddress,
          controller: _emailController,
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Please enter an email';
            }
            if (!RegExp(r'^[^@]+@[^@]+\.[^@]+').hasMatch(val.trim())) {
              return 'Please enter a valid email';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        
        TactileInput(
          labelText: 'Password',
          hintText: '••••••••',
          prefixIcon: Icons.lock_outline,
          obscureText: true,
          controller: _passwordController,
          validator: (val) {
            if (val == null || val.isEmpty) {
              return 'Please enter a password';
            }
            if (val.length < 8) {
              return 'Password must be at least 8 characters';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),

        TactileInput(
          labelText: 'Confirm Password',
          hintText: '••••••••',
          prefixIcon: Icons.lock_reset_outlined,
          obscureText: true,
          controller: _confirmPasswordController,
          validator: (val) {
            if (val == null || val.isEmpty) {
              return 'Please confirm your password';
            }
            if (val != _passwordController.text) {
              return 'Passwords do not match';
            }
            return null;
          },
        ),
        const SizedBox(height: 18),
        
        TactileInput(
          labelText: widget.isCompany ? 'Company Name' : 'College / School Name',
          hintText: widget.isCompany ? 'Tech Corp' : 'State University',
          prefixIcon: Icons.domain_outlined,
          controller: _organizationController,
        ),
        const SizedBox(height: 12),
      ],
    );
  }
}
