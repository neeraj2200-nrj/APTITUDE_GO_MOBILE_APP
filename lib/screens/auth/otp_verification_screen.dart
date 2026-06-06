import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../services/emailjs_service.dart';
import '../../widgets/gradient_button.dart';
import '../../main.dart' show AuthGate;

class OtpVerificationScreen extends StatefulWidget {
  final String username;
  final String email;
  final String password;
  final bool isCompany;
  final String onboardingStatus;
  final String onboardingInterest;
  final String hiringFocus;

  const OtpVerificationScreen({
    Key? key,
    required this.username,
    required this.email,
    required this.password,
    required this.isCompany,
    this.onboardingStatus = '',
    this.onboardingInterest = '',
    this.hiringFocus = '',
  }) : super(key: key);

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final EmailJsService _emailJsService = EmailJsService();
  
  // 6 OTP Box controllers and focus nodes
  final List<TextEditingController> _controllers = List.generate(6, (_) => TextEditingController());
  final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

  String _currentOtp = '';
  bool _isSendingEmail = false;
  bool _isVerifying = false;

  // Timers
  Timer? _expireTimer;
  Timer? _resendTimer;
  int _expireSecondsRemaining = 300; // 5 minutes
  int _resendCooldownSeconds = 30; // 30 seconds

  @override
  void initState() {
    super.initState();
    _generateAndSendOtp();
    _startTimers();
  }

  @override
  void dispose() {
    _expireTimer?.cancel();
    _resendTimer?.cancel();
    for (var controller in _controllers) {
      controller.dispose();
    }
    for (var node in _focusNodes) {
      node.dispose();
    }
    super.dispose();
  }

  void _startTimers() {
    _expireSecondsRemaining = 300;
    _resendCooldownSeconds = 30;

    _expireTimer?.cancel();
    _expireTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_expireSecondsRemaining > 0) {
        setState(() {
          _expireSecondsRemaining--;
        });
      } else {
        timer.cancel();
        _showSnackbar('OTP has expired. Please request a new one.', isError: true);
      }
    });

    _resendTimer?.cancel();
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_resendCooldownSeconds > 0) {
        setState(() {
          _resendCooldownSeconds--;
        });
      } else {
        timer.cancel();
      }
    });
  }

  String _generateOtp() {
    final rand = Random();
    // Generate a number between 100000 and 999999
    return (100000 + rand.nextInt(900000)).toString();
  }

  void _generateAndSendOtp() async {
    setState(() {
      _isSendingEmail = true;
      _currentOtp = _generateOtp();
    });

    print('Generated OTP for ${widget.email}: $_currentOtp');

    try {
      final success = await _emailJsService.sendOtpEmail(
        email: widget.email,
        otp: _currentOtp,
        username: widget.username,
      );

      if (success) {
        _showSnackbar('A 6-digit verification code has been sent to your email.');
      } else {
        _showSnackbar('Failed to send verification email. Please try again.', isError: true);
      }
    } catch (e) {
      final bool isPlaceholderKey = AppConfig.emailJsPublicKey.contains('xxxxxx') ||
          AppConfig.emailJsServiceId.contains('xxxxxx') ||
          AppConfig.emailJsTemplateId.contains('xxxxxx');

      if (isPlaceholderKey || e.toString().contains('Public Key is invalid') || e.toString().contains('400')) {
        print('EmailJS integration error (using debug fallback): $e');
        _showDebugDialog();
      } else {
        _showSnackbar('Error sending email: ${e.toString()}', isError: true);
      }
    } finally {
      if (mounted) {
        setState(() {
          _isSendingEmail = false;
        });
      }
    }
  }

  void _showDebugDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.bug_report, color: AppConfig.accentColor),
            SizedBox(width: 8),
            Text('Debug Mode OTP', style: TextStyle(fontFamily: 'Outfit')),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'EmailJS credentials are not configured or are invalid. In debug mode, your 6-digit verification code is:',
              style: TextStyle(height: 1.4),
            ),
            const SizedBox(height: 16),
            Center(
              child: SelectableText(
                _currentOtp,
                style: const TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: AppConfig.primaryColor,
                  fontFamily: 'Outfit',
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              // Auto-fill the boxes for developer convenience
              for (int i = 0; i < 6; i++) {
                _controllers[i].text = _currentOtp[i];
              }
              Navigator.pop(context);
              _focusNodes[5].requestFocus();
              _verifyOtp(); // Auto-verify
            },
            child: const Text('Auto-fill & Verify'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }

  void _resendOtp() {
    if (_resendCooldownSeconds > 0) return;

    // Reset controllers
    for (var controller in _controllers) {
      controller.clear();
    }
    _focusNodes[0].requestFocus();

    _generateAndSendOtp();
    _startTimers();
  }

  void _showSnackbar(String message, {bool isError = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontFamily: 'Outfit')),
        backgroundColor: isError ? AppConfig.dangerColor : AppConfig.successColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Handle clipboard paste in OTP fields
  void _handlePaste(String pastedText) {
    // Check if pasted text is exactly 6 digits
    final cleanDigits = pastedText.trim().replaceAll(RegExp(r'\D'), '');
    if (cleanDigits.length == 6) {
      for (int i = 0; i < 6; i++) {
        _controllers[i].text = cleanDigits[i];
      }
      _focusNodes[5].requestFocus();
      _verifyOtp();
    }
  }

  void _verifyOtp() async {
    // Construct OTP string from the controllers
    String enteredOtp = _controllers.map((c) => c.text).join();
    
    if (enteredOtp.length < 6) {
      _showSnackbar('Please enter the full 6-digit code.', isError: true);
      return;
    }

    if (_expireSecondsRemaining <= 0) {
      _showSnackbar('This OTP has expired. Please request a new one.', isError: true);
      return;
    }

    if (enteredOtp != _currentOtp) {
      _showSnackbar('Invalid verification code. Please try again.', isError: true);
      return;
    }

    // OTP is correct! Now execute the registration in Hive
    setState(() {
      _isVerifying = true;
    });

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final success = await authProvider.register(
      widget.username,
      widget.email,
      widget.password,
      widget.isCompany,
      onboardingStatus: widget.onboardingStatus,
      onboardingInterest: widget.onboardingInterest,
      hiringFocus: widget.hiringFocus,
    );

    setState(() {
      _isVerifying = false;
    });

    if (success) {
      _showSuccessScreen();
    } else {
      _showSnackbar(authProvider.errorMessage ?? 'Registration failed during database save.', isError: true);
    }
  }

  void _showSuccessScreen() {
    Navigator.pushReplacement(
      context,
      PageRouteBuilder(
        pageBuilder: (context, animation, secondaryAnimation) => const VerificationSuccessScreen(),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Format timers
    String expirationText = '${(_expireSecondsRemaining ~/ 60).toString().padLeft(2, '0')}:${(_expireSecondsRemaining % 60).toString().padLeft(2, '0')}';
    
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: NetworkImage(
              isDark
                  ? 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&q=80&w=1200'
                  : 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=1200',
            ),
            fit: BoxFit.cover,
            opacity: isDark ? 0.12 : 0.08,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                padding: const EdgeInsets.all(32.0),
                decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppConfig.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_read_outlined,
                          size: 48,
                          color: AppConfig.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Titles
                    const Text(
                      'Verify Your Email',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'We sent a 6-digit verification code to:\n${widget.email}',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: AppConfig.textMuted,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // OTP Boxes row
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (index) => _buildOtpBox(index, isDark)),
                    ),
                    const SizedBox(height: 16),

                    // Expiration countdown
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: _expireSecondsRemaining < 60 ? AppConfig.dangerColor : AppConfig.textMuted,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _expireSecondsRemaining > 0
                                ? 'Code expires in $expirationText'
                                : 'Code expired',
                            style: TextStyle(
                              color: _expireSecondsRemaining < 60 ? AppConfig.dangerColor : AppConfig.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Verify Button
                    GradientButton(
                      text: 'Verify & Register',
                      isLoading: _isVerifying || _isSendingEmail,
                      onPressed: _verifyOtp,
                    ),
                    const SizedBox(height: 24),

                    // Resend and cancel actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text(
                            'Change Email',
                            style: TextStyle(color: AppConfig.textMuted),
                          ),
                        ),
                        TextButton(
                          onPressed: _resendCooldownSeconds == 0 ? _resendOtp : null,
                          child: Text(
                            _resendCooldownSeconds > 0
                                ? 'Resend in ${_resendCooldownSeconds}s'
                                : 'Resend Code',
                            style: TextStyle(
                              color: _resendCooldownSeconds > 0
                                  ? AppConfig.textMuted
                                  : AppConfig.primaryColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(int index, bool isDark) {
    return Container(
      width: 44,
      height: 54,
      decoration: BoxDecoration(
        color: isDark ? Colors.black26 : Colors.white54,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focusNodes[index].hasFocus
              ? AppConfig.primaryColor
              : Colors.grey.withOpacity(0.3),
          width: 2,
        ),
      ),
      child: Center(
        child: TextField(
          controller: _controllers[index],
          focusNode: _focusNodes[index],
          keyboardType: TextInputType.number,
          textAlign: TextAlign.center,
          maxLength: 1,
          style: const TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            fontFamily: 'Outfit',
          ),
          decoration: const InputDecoration(
            counterText: '',
            border: InputBorder.none,
            contentPadding: EdgeInsets.zero,
          ),
          inputFormatters: [
            FilteringTextInputFormatter.digitsOnly,
          ],
          onChanged: (value) {
            // Handle paste if a multi-digit number is inputted
            if (value.length > 1) {
              _handlePaste(value);
              return;
            }

            if (value.isNotEmpty) {
              if (index < 5) {
                _focusNodes[index + 1].requestFocus();
              } else {
                _focusNodes[index].unfocus();
                _verifyOtp(); // Auto-verify on last box filled
              }
            } else {
              // Deletion
              if (index > 0) {
                _focusNodes[index - 1].requestFocus();
              }
            }
          },
        ),
      ),
    );
  }
}

// ── SUCCESS SCREEN ──

class VerificationSuccessScreen extends StatelessWidget {
  const VerificationSuccessScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          image: DecorationImage(
            image: NetworkImage(
              isDark
                  ? 'https://images.unsplash.com/photo-1519681393784-d120267933ba?auto=format&fit=crop&q=80&w=1200'
                  : 'https://images.unsplash.com/photo-1507525428034-b723cf961d3e?auto=format&fit=crop&q=80&w=1200',
            ),
            fit: BoxFit.cover,
            opacity: isDark ? 0.12 : 0.08,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Container(
                padding: const EdgeInsets.all(32.0),
                decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: AppConfig.successColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check_circle_outline,
                          size: 72,
                          color: AppConfig.successColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Success Texts
                    const Text(
                      'Email Verified!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Outfit',
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Your registration has been completed successfully. You can now log in and access your candidate or recruiter portal.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: AppConfig.textMuted,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 40),

                    // Proceed Button
                    GradientButton(
                      text: 'Go to Sign In',
                      onPressed: () {
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (context) => const AuthGate()),
                          (route) => false,
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
