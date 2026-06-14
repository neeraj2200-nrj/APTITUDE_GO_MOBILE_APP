import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config.dart';
import 'package:flutter/services.dart';
import '../providers/admin_provider.dart';
import '../services/integrity_service.dart';
import 'tactile_glass_widgets.dart';

enum IntegrityState { safe, warning, critical, terminated }

typedef IntegrityBuilder = Widget Function(
  BuildContext context,
  int score,
  IntegrityState state,
  String? lastViolationMessage,
);

class TestIntegrityGuard extends StatefulWidget {
  final bool isSolo;
  final VoidCallback onTerminated;
  final IntegrityBuilder builder;

  const TestIntegrityGuard({
    Key? key,
    required this.isSolo,
    required this.onTerminated,
    required this.builder,
  }) : super(key: key);

  @override
  State<TestIntegrityGuard> createState() => _TestIntegrityGuardState();
}

class _TestIntegrityGuardState extends State<TestIntegrityGuard> with WidgetsBindingObserver {
  int _score = 100;
  String? _lastViolationMessage;
  Timer? _pollingTimer;
  
  // Cooldowns and grace periods to prevent false positives and double deductions
  bool _appSwitchCooldown = false;
  bool _splitScreenPenalized = false;
  bool _screenRecordingPenalized = false;
  
  DateTime? _lastSplitScreenViolationTime;
  DateTime? _lastScreenRecordingViolationTime;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeProtections();
    
    // Set up method call handler for screenshot/capture attempts
    const MethodChannel('com.aptitudego.integrity/protection').setMethodCallHandler((call) async {
      if (call.method == 'onScreenshotAttempted') {
        _handleScreenshotAttempted();
      }
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pollingTimer?.cancel();
    _disableProtections();
    const MethodChannel('com.aptitudego.integrity/protection').setMethodCallHandler(null);
    super.dispose();
  }

  void _handleScreenshotAttempted() {
    if (!mounted) return;
    final admin = Provider.of<AdminProvider>(context, listen: false);
    if (!admin.antiMalpracticeEnabled) return;

    final screenshotEnabled = widget.isSolo ? admin.soloScreenshotEnabled : admin.recruiterScreenshotEnabled;
    if (!screenshotEnabled) return;

    _deductScore(10, "Screenshot or Screen Capture Attempt Detected.");
    _showWarningBanner("Violation: Screenshot Attempt Blocked! -10 Points.");
  }

  void _initializeProtections() async {
    final admin = Provider.of<AdminProvider>(context, listen: false);
    
    // Check if malpractice system is enabled globally
    if (!admin.antiMalpracticeEnabled) return;

    final screenshotEnabled = widget.isSolo ? admin.soloScreenshotEnabled : admin.recruiterScreenshotEnabled;
    final splitScreenEnabled = widget.isSolo ? admin.soloSplitScreenEnabled : admin.recruiterSplitScreenEnabled;
    final recordingEnabled = widget.isSolo ? admin.soloScreenRecordingEnabled : admin.recruiterScreenRecordingEnabled;

    // 1. Force fullscreen immersive mode
    await IntegrityService.setImmersiveMode(true);

    // 2. Enable FLAG_SECURE if screenshot prevention is enabled
    if (screenshotEnabled) {
      await IntegrityService.setSecureScreen(true);
    }

    // 3. Start periodic timer to check split screen and screen recording (every 2 seconds)
    if (splitScreenEnabled || recordingEnabled) {
      _pollingTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
        if (splitScreenEnabled) {
          _checkSplitScreen();
        }
        if (recordingEnabled) {
          _checkScreenRecording();
        }
      });
    }
  }

  void _disableProtections() async {
    // Clear FLAG_SECURE on dispose
    await IntegrityService.setSecureScreen(false);
  }

  // App Lifecycle Listener for app switching/backgrounding
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final admin = Provider.of<AdminProvider>(context, listen: false);
    if (!admin.antiMalpracticeEnabled) return;
    
    final appSwitchEnabled = widget.isSolo ? admin.soloAppSwitchEnabled : admin.recruiterAppSwitchEnabled;
    if (!appSwitchEnabled) return;

    if (state == AppLifecycleState.paused || state == AppLifecycleState.inactive) {
      _handleAppSwitchViolation();
    }
  }

  void _handleAppSwitchViolation() {
    if (_appSwitchCooldown) return;
    
    _appSwitchCooldown = true;
    // Cooldown of 4 seconds to avoid double trigger during app transition
    Timer(const Duration(seconds: 4), () {
      _appSwitchCooldown = false;
    });

    _deductScore(15, "App Switch Detected (Minimized or switched apps).");
    _showWarningBanner("Warning: Switch App Detected! -15 Points.");
  }

  void _checkSplitScreen() async {
    final bool isSplit = await IntegrityService.isInMultiWindowMode();
    if (isSplit) {
      final now = DateTime.now();
      // Allow a 10-second grace period between deductions so user has time to close split screen
      if (!_splitScreenPenalized || 
          (_lastSplitScreenViolationTime != null && 
           now.difference(_lastSplitScreenViolationTime!).inSeconds >= 10)) {
        
        _splitScreenPenalized = true;
        _lastSplitScreenViolationTime = now;
        
        _deductScore(25, "Split Screen or Multi-Window Mode Detected.");
        _showWarningBanner("Violation: Split Screen Mode Detected! -25 Points.");
      }
    } else {
      // Reset penalty trigger if they close split screen
      _splitScreenPenalized = false;
    }
  }

  void _checkScreenRecording() async {
    final bool isRecording = await IntegrityService.isScreenRecording();
    if (isRecording) {
      final now = DateTime.now();
      // Allow a 10-second grace period between deductions for screen recording
      if (!_screenRecordingPenalized || 
          (_lastScreenRecordingViolationTime != null && 
           now.difference(_lastScreenRecordingViolationTime!).inSeconds >= 10)) {
        
        _screenRecordingPenalized = true;
        _lastScreenRecordingViolationTime = now;
        
        _deductScore(30, "Screen Recording or Display Mirroring Detected.");
        _showWarningBanner("Violation: Screen Recording Detected! -30 Points.");
      }
    } else {
      _screenRecordingPenalized = false;
    }
  }

  void _deductScore(int points, String message) {
    if (_score <= 0) return;

    setState(() {
      _score = (_score - points).clamp(0, 100);
      _lastViolationMessage = message;
    });

    if (_score == 0) {
      _pollingTimer?.cancel();
      widget.onTerminated();
    }
  }

  void _showWarningBanner(String message) {
    if (!mounted) return;
    
    // Non-intrusive bottom snackbar alert for violations
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.warning_amber_rounded, color: Colors.white, size: 22),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                  color: Colors.white,
                ),
              ),
            ),
          ],
        ),
        backgroundColor: AppConfig.dangerColor,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      ),
    );
  }

  IntegrityState get _integrityState {
    if (_score >= 70) return IntegrityState.safe;
    if (_score >= 40) return IntegrityState.warning;
    if (_score > 0) return IntegrityState.critical;
    return IntegrityState.terminated;
  }

  @override
  Widget build(BuildContext context) {
    final state = _integrityState;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      children: [
        // Renders the underlying test interface content
        widget.builder(context, _score, state, _lastViolationMessage),

        // Visual warning overlays for Warning/Critical states
        if (state == IntegrityState.critical)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppConfig.dangerColor.withOpacity(0.3),
                    width: 6,
                  ),
                ),
                child: const PulseOverlayWidget(),
              ),
            ),
          ),
          
        if (state == IntegrityState.warning)
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Colors.amber.withOpacity(0.25),
                    width: 4,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class PulseOverlayWidget extends StatefulWidget {
  const PulseOverlayWidget({Key? key}) : super(key: key);

  @override
  State<PulseOverlayWidget> createState() => _PulseOverlayWidgetState();
}

class _PulseOverlayWidgetState extends State<PulseOverlayWidget> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);
    
    _animation = Tween<double>(begin: 0.0, end: 0.15).animate(_controller);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animation,
      builder: (context, child) {
        return Container(
          color: AppConfig.dangerColor.withOpacity(_animation.value),
        );
      },
    );
  }
}
