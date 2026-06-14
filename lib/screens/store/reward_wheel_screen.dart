import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/store_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';

class RewardWheelScreen extends StatefulWidget {
  const RewardWheelScreen({Key? key}) : super(key: key);

  @override
  State<RewardWheelScreen> createState() => _RewardWheelScreenState();
}

class _RewardWheelScreenState extends State<RewardWheelScreen> {
  double _rotationAngle = 0.0;
  bool _isSpinning = false;
  String? _spinResultLabel;
  List<Map<String, dynamic>> _segments = [];

  @override
  void initState() {
    super.initState();
    final store = Provider.of<StoreProvider>(context, listen: false);
    _segments = store.fetchWeeklyWheelSegments();
  }

  void _spin() async {
    if (_isSpinning) return;
    
    setState(() {
      _isSpinning = true;
      _spinResultLabel = null;
    });

    final store = Provider.of<StoreProvider>(context, listen: false);
    final result = await store.processSpin();

    if (result != null) {
      final String label = result['reward_label'];
      final int targetIdx = result['reward_index'];

      if (targetIdx < 0 || targetIdx >= _segments.length) {
        setState(() {
          _isSpinning = false;
        });
        return;
      }

      // Segment math:
      // The wheel is split into 6 segments, each 60 degrees (pi/3 radians)
      // To align with indicator at top, we calculate angle offsets.
      // Each index aligns to: 360 - (targetIdx * 60) degrees
      // Let's spin multiple full turns (e.g. 5) plus the target offset.
      
      final double targetDegrees = 5 * 360 + (360 - (targetIdx * 60.0));
      final double targetRadians = targetDegrees * (pi / 180.0);

      setState(() {
        _rotationAngle = targetRadians;
      });

      // Wait for spin animation to finish (3.5s)
      Future.delayed(const Duration(milliseconds: 3600), () {
        if (mounted) {
          setState(() {
            _isSpinning = false;
            _spinResultLabel = label;
          });
          // Reload user profile in AuthProvider to update coins/lives in header
          Provider.of<AuthProvider>(context, listen: false).fetchProfile();
          _showRewardDialog(label);
        }
      });
    } else {
      if (mounted) {
        setState(() {
          _isSpinning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: AppConfig.dangerColor,
            content: Text(
              store.errorMessage ?? 'Spin processing failed.',
              style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        );
      }
    }
  }

  void _showRewardDialog(String label) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Center(
          child: Text(
            '🎉 Congratulations! 🎉',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'You won:',
              style: GoogleFonts.plusJakartaSans(fontSize: 14, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                color: AppConfig.primaryColor,
              ),
            ),
          ],
        ),
        actions: [
          Center(
            child: TextButton(
              onPressed: () {
                Navigator.pop(context); // Close dialog
                Navigator.pop(context); // Return to store
              },
              child: Text(
                'Claim Reward', 
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return EtherealBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios, color: isDark ? AppConfig.textLight : AppConfig.textDark),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'Weekly Reward Wheel', 
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.bold,
              color: isDark ? AppConfig.textLight : AppConfig.textDark,
            ),
          ),
          backgroundColor: Colors.transparent,
          elevation: 0,
        ),
        body: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Spin and Win!',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24, 
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Claim your weekly rewards directly credited to your account profile.',
                textAlign: TextAlign.center,
                style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 16),
              
              // Tickets Status Display
              Consumer<StoreProvider>(
                builder: (context, store, child) {
                  final hasFree = store.spinEligible;
                  final tickets = store.ownedTicketsCount;
                  return Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 20),
                      decoration: BoxDecoration(
                        color: hasFree ? AppConfig.successColor.withOpacity(0.1) : Colors.amber.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: hasFree ? AppConfig.successColor.withOpacity(0.3) : Colors.orangeAccent.withOpacity(0.3),
                          width: 1.5,
                        ),
                      ),
                      child: Text(
                        hasFree
                            ? '🎉 FREE Weekly Spin Available!'
                            : '🎫 Extra Spin Costs 1 Ticket (You have: $tickets)',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                          color: hasFree ? AppConfig.successColor : Colors.orangeAccent,
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 24),
              
              // Animated Spin Wheel Widget with neon glow
              Expanded(
                child: Center(
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: AppConfig.primaryColor.withOpacity(isDark ? 0.35 : 0.2),
                          blurRadius: 40,
                          spreadRadius: 8,
                        ),
                      ],
                    ),
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // Rotation Builder
                        TweenAnimationBuilder<double>(
                          tween: Tween<double>(begin: 0.0, end: _rotationAngle),
                          duration: const Duration(milliseconds: 3500),
                          curve: Curves.decelerate,
                          builder: (context, angle, child) {
                            return Transform.rotate(
                              angle: angle,
                              child: CustomPaint(
                                size: const Size(280, 280),
                                painter: WheelPainter(segments: _segments, isDark: isDark),
                              ),
                            );
                          },
                        ),
                        
                        // Center pin / spinner hub
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            color: isDark ? const Color(0xFF1B1E30) : Colors.white,
                            shape: BoxShape.circle,
                            boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.stars_rounded,
                              color: AppConfig.primaryColor,
                              size: 24,
                            ),
                          ),
                        ),
                        
                        // Arrow indicator at the top pointing down
                        Positioned(
                          top: 2,
                          child: Transform.rotate(
                            angle: pi,
                            child: Icon(
                              Icons.play_arrow_rounded,
                              color: AppConfig.dangerColor,
                              size: 36,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              
              if (_spinResultLabel != null)
                Text(
                  'Result: $_spinResultLabel',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.w800, 
                    fontSize: 20, 
                    color: AppConfig.secondaryColor,
                  ),
                ),
                
              const SizedBox(height: 24),
              
              Consumer<StoreProvider>(
                builder: (context, store, child) {
                  final bool hasFree = store.spinEligible;
                  final int tickets = store.ownedTicketsCount;
                  final bool canSpin = hasFree || tickets > 0;
                  
                  return TactileButton(
                    text: _isSpinning 
                        ? 'Spinning...' 
                        : (hasFree ? 'SPIN NOW! (FREE)' : (tickets > 0 ? 'SPIN (1 TICKET)' : 'NO SPINS LEFT')),
                    isLoading: _isSpinning,
                    onPressed: (canSpin && !_isSpinning) ? _spin : null,
                  );
                },
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }
}

// Custom Painter to draw segments
class WheelPainter extends CustomPainter {
  final List<Map<String, dynamic>> segments;
  final bool isDark;

  WheelPainter({required this.segments, required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    final double radius = size.width / 2;
    final Offset center = Offset(radius, radius);
    final paint = Paint()
      ..style = PaintingStyle.fill;
      
    final double sweepAngle = 2 * pi / segments.length;

    for (int i = 0; i < segments.length; i++) {
      final dynamic colorVal = segments[i]['color'];
      paint.color = colorVal is Color ? colorVal : Color(colorVal as int);
      final double startAngle = i * sweepAngle - pi / 2; // Offset start so 0 is at top-ish
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Draw segment text labels (icon + label)
      final double textAngle = startAngle + sweepAngle / 2;
      final double x = center.dx + (radius * 0.62) * cos(textAngle);
      final double y = center.dy + (radius * 0.62) * sin(textAngle);
      
      final textSpan = TextSpan(
        children: [
          TextSpan(
            text: '${String.fromCharCode(segments[i]['iconCode'])}\n',
            style: const TextStyle(
              fontFamily: 'MaterialIcons',
              fontSize: 18,
              color: Colors.white,
            ),
          ),
          TextSpan(
            text: segments[i]['label'] ?? "",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.5,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      );
      
      final textPainter = TextPainter(
        text: textSpan,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      )..layout();
      
      canvas.save();
      canvas.translate(x, y);
      // Rotate text to follow segment angle
      canvas.rotate(textAngle + pi / 2);
      textPainter.paint(
        canvas,
        Offset(-textPainter.width / 2, -textPainter.height / 2),
      );
      canvas.restore();
    }

    // Draw border outline
    final borderPaint = Paint()
      ..color = isDark ? Colors.white24 : Colors.black12
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(center, radius, borderPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
