import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../services/emailjs_service.dart';
import '../../widgets/tactile_glass_widgets.dart';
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

    print('Generated OTP for ${widget.email}: _currentOtp');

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
        backgroundColor: AppConfig.surfaceContainer,
        title: Row(
          children: [
            const Icon(Icons.bug_report, color: AppConfig.primaryLightColor),
            const SizedBox(width: 8),
            Text(
              'Debug Mode OTP',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'EmailJS credentials are not configured or are invalid. In debug mode, your 6-digit verification code is:',
              style: GoogleFonts.plusJakartaSans(height: 1.4),
            ),
            const SizedBox(height: 20),
            Center(
              child: SelectableText(
                _currentOtp,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 4,
                  color: AppConfig.primaryColor,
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
            child: Text(
              'Auto-fill & Verify',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Close',
              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted),
            ),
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
        content: Text(message, style: GoogleFonts.plusJakartaSans()),
        backgroundColor: isError ? AppConfig.dangerColor : AppConfig.successColor,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  // Handle clipboard paste in OTP fields
  void _handlePaste(String pastedText) {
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
    String expirationText = '${(_expireSecondsRemaining ~/ 60).toString().padLeft(2, '0')}:${(_expireSecondsRemaining % 60).toString().padLeft(2, '0')}';
    
    return EtherealBackground(
      child: Center(
        child: SingleChildScrollView(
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
                ],
              ),
              const SizedBox(height: 8),
              
              // Verify OTP Container
              GlassCard(
                padding: const EdgeInsets.all(28.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Header Icon inside glowing ring
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppConfig.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.mark_email_read_outlined,
                          size: 40,
                          color: AppConfig.primaryColor,
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),

                    Text(
                      'Verify OTP',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'We sent a 6-digit verification code to:\n${widget.email}',
                      textAlign: TextAlign.center,
                      style: GoogleFonts.plusJakartaSans(
                        color: isDark ? Colors.white60 : Colors.black54,
                        fontSize: 14,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // OTP Digit Boxes
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: List.generate(6, (index) => _buildOtpBox(index, isDark)),
                    ),
                    const SizedBox(height: 20),

                    // Timer Display
                    Center(
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.timer_outlined,
                            size: 16,
                            color: _expireSecondsRemaining < 60 ? AppConfig.dangerColor : AppConfig.primaryColor,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            _expireSecondsRemaining > 0
                                ? 'Code expires in $expirationText'
                                : 'Code expired',
                            style: GoogleFonts.plusJakartaSans(
                              color: _expireSecondsRemaining < 60 ? AppConfig.dangerColor : AppConfig.textDark,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Submit
                    TactileButton(
                      text: 'Verify & Register',
                      isLoading: _isVerifying || _isSendingEmail,
                      onPressed: _verifyOtp,
                      icon: Icons.check,
                    ),
                    const SizedBox(height: 24),

                    // Footer actions
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: Text(
                            'Change Email',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppConfig.textMuted,
                              fontWeight: FontWeight.w600,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: _resendCooldownSeconds == 0 ? _resendOtp : null,
                          child: Text(
                            _resendCooldownSeconds > 0
                                ? 'Resend in ${_resendCooldownSeconds}s'
                                : 'Resend Code',
                            style: GoogleFonts.plusJakartaSans(
                              color: _resendCooldownSeconds > 0
                                  ? AppConfig.textMuted
                                  : AppConfig.primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildOtpBox(int index, bool isDark) {
    return Container(
      width: 42,
      height: 52,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF171926) : const Color(0xFFECEEF4),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: _focusNodes[index].hasFocus
              ? AppConfig.primaryColor
              : (isDark ? const Color(0xFF282B3E) : const Color(0xFFD1D9E6)),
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
          style: GoogleFonts.plusJakartaSans(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: isDark ? AppConfig.textLight : AppConfig.textDark,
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
            if (value.length > 1) {
              _handlePaste(value);
              return;
            }

            if (value.isNotEmpty) {
              if (index < 5) {
                _focusNodes[index + 1].requestFocus();
              } else {
                _focusNodes[index].unfocus();
                _verifyOtp();
              }
            } else {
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

    return EtherealBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: GlassCard(
            padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 36.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Glowing Check Icon
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppConfig.successColor.withOpacity(0.1),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_outline,
                      size: 64,
                      color: AppConfig.successColor,
                    ),
                  ),
                ),
                const SizedBox(height: 28),

                Text(
                  'Email Verified!',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  'Your registration has been completed successfully. You can now sign in and access your personalized portal.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    color: isDark ? Colors.white60 : Colors.black54,
                    height: 1.5,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 36),

                // Button
                TactileButton(
                  text: 'Go to Sign In',
                  onPressed: () {
                    Navigator.pushAndRemoveUntil(
                      context,
                      MaterialPageRoute(builder: (context) => const AuthGate()),
                      (route) => false,
                    );
                  },
                  icon: Icons.login,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
