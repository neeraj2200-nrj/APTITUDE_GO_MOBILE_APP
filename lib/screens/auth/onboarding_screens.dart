import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/gradient_button.dart';
import '../../main.dart' show AuthGate;
import 'email_sent_screen.dart';
import 'login_screen.dart';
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

  void _nextStep() {
    int maxSteps = widget.isCompany ? 1 : 2;
    if (_currentStep < maxSteps) {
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
            title: const Text('Validation Error', style: TextStyle(fontFamily: 'Outfit')),
            content: const Text('Passwords do not match. Please verify your entries.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    // Check if credentials (username and email) are unique locally before proceeding
    final isUnique = authProvider.checkCredentialsUnique(
      _fullNameController.text.trim(),
      _emailController.text.trim(),
    );

    if (!isUnique) {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Registration Failed', style: TextStyle(fontFamily: 'Outfit')),
            content: Text(authProvider.errorMessage ?? 'Name or email already exists.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('OK'),
              ),
            ],
          ),
        );
      }
      return;
    }

    // Navigate to OTP Verification Screen, passing the form inputs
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

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.isCompany ? 'Recruiter Onboarding' : 'Candidate Onboarding',
          style: const TextStyle(fontFamily: 'Outfit'),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _prevStep,
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Step indicator
              _buildStepIndicator(),
              const SizedBox(height: 32),
              
              // Dynamic Step View
              Expanded(
                child: SingleChildScrollView(
                  child: Form(
                    key: _formKey,
                    child: _buildStepContent(isDark),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              
              // Bottom Buttons
              Row(
                children: [
                  if (_currentStep > 0)
                    Expanded(
                      child: OutlinedButton(
                        onPressed: _prevStep,
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          side: const BorderSide(color: AppConfig.primaryColor),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        child: const Text('Back', style: TextStyle(color: AppConfig.primaryColor)),
                      ),
                    ),
                  if (_currentStep > 0) const SizedBox(width: 16),
                  Expanded(
                    child: Consumer<AuthProvider>(
                      builder: (context, auth, child) {
                        int maxSteps = widget.isCompany ? 1 : 2;
                        return GradientButton(
                          text: _currentStep == maxSteps ? 'Sign Up' : 'Next',
                          isLoading: auth.isLoading,
                          onPressed: _nextStep,
                        );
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

  Widget _buildStepIndicator() {
    int totalSteps = widget.isCompany ? 2 : 3;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(totalSteps, (index) {
        bool isActive = index <= _currentStep;
        return Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: isActive ? AppConfig.primaryColor : Colors.grey[700],
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
            if (index < totalSteps - 1)
              Container(
                width: 40,
                height: 3,
                color: index < _currentStep ? AppConfig.primaryColor : Colors.grey[700],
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What is your current status?',
          style: TextStyle(fontFamily: 'Outfit', fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Select the status that matches you best', style: TextStyle(color: AppConfig.textMuted)),
        const SizedBox(height: 24),
        ..._statuses.map((status) {
          bool selected = _selectedStatus == status;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: selected ? AppConfig.primaryColor.withOpacity(0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppConfig.primaryColor : Colors.grey.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: RadioListTile<String>(
              title: Text(status, style: const TextStyle(fontWeight: FontWeight.bold)),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What is your field of interest?',
          style: TextStyle(fontFamily: 'Outfit', fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('This helps us prioritize questions tailored to your field', style: TextStyle(color: AppConfig.textMuted)),
        const SizedBox(height: 24),
        ..._interests.map((interest) {
          bool selected = _selectedInterest == interest;
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            decoration: BoxDecoration(
              color: selected ? AppConfig.primaryColor.withOpacity(0.1) : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppConfig.primaryColor : Colors.grey.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: RadioListTile<String>(
              title: Text(interest, style: const TextStyle(fontWeight: FontWeight.bold)),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'What is your hiring focus?',
          style: TextStyle(fontFamily: 'Outfit', fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Enter domains you focus on hiring (e.g. Full Stack, Data Science, MBA Finance)', style: TextStyle(color: AppConfig.textMuted)),
        const SizedBox(height: 24),
        TextFormField(
          controller: _hiringFocusController,
          decoration: const InputDecoration(
            labelText: 'Hiring Focus',
            prefixIcon: Icon(Icons.work_outline),
            hintText: 'e.g. IT Software, Finance',
          ),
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
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Create Your Credentials',
          style: TextStyle(fontFamily: 'Outfit', fontSize: 22, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        const Text('Fill in the final details to set up your profile', style: TextStyle(color: AppConfig.textMuted)),
        const SizedBox(height: 24),
        
        TextFormField(
          controller: _fullNameController,
          decoration: const InputDecoration(
            labelText: 'Full Name',
            prefixIcon: Icon(Icons.person_outline),
          ),
          validator: (val) {
            if (val == null || val.trim().isEmpty) {
              return 'Please enter your full name';
            }
            return null;
          },
        ),
        const SizedBox(height: 16),
        
        TextFormField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          decoration: const InputDecoration(
            labelText: 'Email Address',
            prefixIcon: Icon(Icons.email_outlined),
          ),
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
        const SizedBox(height: 16),
        
        TextFormField(
          controller: _passwordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Password',
            prefixIcon: Icon(Icons.lock_outline),
          ),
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
        const SizedBox(height: 16),

        TextFormField(
          controller: _confirmPasswordController,
          obscureText: true,
          decoration: const InputDecoration(
            labelText: 'Confirm Password',
            prefixIcon: Icon(Icons.lock_reset_outlined),
          ),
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
        const SizedBox(height: 16),
        
        TextFormField(
          controller: _organizationController,
          decoration: InputDecoration(
            labelText: widget.isCompany ? 'Company Name' : 'College / School Name',
            prefixIcon: const Icon(Icons.domain_outlined),
          ),
        ),
      ],
    );
  }
}
