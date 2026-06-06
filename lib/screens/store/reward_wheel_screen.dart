import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/store_provider.dart';
import '../../widgets/gradient_button.dart';

class RewardWheelScreen extends StatefulWidget {
  const RewardWheelScreen({Key? key}) : super(key: key);

  @override
  State<RewardWheelScreen> createState() => _RewardWheelScreenState();
}

class _RewardWheelScreenState extends State<RewardWheelScreen> {
  double _rotationAngle = 0.0;
  bool _isSpinning = false;
  String? _spinResultLabel;
  
  final List<Map<String, dynamic>> _segments = [
    {'label': '+2 Life ❤️', 'color': Colors.redAccent},
    {'label': '20 Coins 💰', 'color': Colors.amber},
    {'label': '30 Coins 💰', 'color': Colors.orange},
    {'label': '50 Coins 💰', 'color': Colors.teal},
    {'label': 'Golden Frame 🖼️', 'color': Colors.purple},
    {'label': '+1 Life ❤️', 'color': Colors.pink},
  ];

  void _spin() async {
    if (_isSpinning) return;
    
    setState(() {
      _isSpinning = true;
      _spinResultLabel = null;
    });

    final store = Provider.of<StoreProvider>(context, listen: false);
    final result = await store.processSpin();

    if (result != null) {
      final int rewardIdx = result['reward_index'];
      final String label = result['reward_label'];

      // Segment math:
      // The wheel is split into 6 segments, each 60 degrees (pi/3 radians)
      // Segment indices go clockwise: 0 at top-right, etc.
      // To align with indicator at top, we calculate angle offsets.
      // Each index aligns to: 360 - (rewardIdx * 60) degrees
      // Let's spin multiple full turns (e.g. 5) plus the target offset.
      
      final double targetDegrees = 5 * 360 + (360 - (rewardIdx * 60.0));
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
          _showRewardDialog(label);
        }
      });
    } else {
      if (mounted) {
        setState(() {
          _isSpinning = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(store.errorMessage ?? 'Spin processing failed.')),
        );
      }
    }
  }

  void _showRewardDialog(String label) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Center(
          child: Text(
            '🎉 Congratulations! 🎉',
            style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold),
          ),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'You won:',
              style: TextStyle(fontSize: 14, color: AppConfig.textMuted),
            ),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'Outfit',
                fontSize: 24,
                fontWeight: FontWeight.w900,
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
              child: const Text('Claim Reward', style: TextStyle(fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Monthly Reward Wheel', style: TextStyle(fontFamily: 'Outfit')),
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
                'Spin and Win!',
                textAlign: TextAlign.center,
                style: TextStyle(fontFamily: 'Outfit', fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'Claim your monthly rewards directly credited to your account profile.',
                textAlign: TextAlign.center,
                style: TextStyle(color: AppConfig.textMuted),
              ),
              const SizedBox(height: 40),
              
              // Animated Spin Wheel Widget
              Expanded(
                child: Center(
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
                          color: isDark ? AppConfig.cardDark : Colors.white,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withOpacity(0.3),
                              blurRadius: 8,
                            ),
                          ],
                        ),
                        child: const Center(
                          child: Text(
                            '🎡',
                            style: TextStyle(fontSize: 20),
                          ),
                        ),
                      ),
                      
                      // Arrow indicator at the top pointing down
                      Positioned(
                        top: 2,
                        child: Transform.rotate(
                          angle: pi,
                          child: const Icon(
                            Icons.play_arrow,
                            color: Colors.red,
                            size: 32,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              const SizedBox(height: 32),
              
              if (_spinResultLabel != null)
                Text(
                  'Result: $_spinResultLabel',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: AppConfig.primaryColor),
                ),
                
              const SizedBox(height: 24),
              
              GradientButton(
                text: _isSpinning ? 'Spinning...' : 'SPIN NOW!',
                isLoading: _isSpinning,
                onPressed: _spin,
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
      paint.color = segments[i]['color'];
      final double startAngle = i * sweepAngle - pi / 2; // Offset start so 0 is at top-ish
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle,
        true,
        paint,
      );

      // Draw segment text labels
      final double textAngle = startAngle + sweepAngle / 2;
      final double x = center.dx + (radius * 0.65) * cos(textAngle);
      final double y = center.dy + (radius * 0.65) * sin(textAngle);
      
      final textSpan = TextSpan(
        text: segments[i]['label'].split(' ')[0], // simple label word
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.bold,
        ),
      );
      
      final textPainter = TextPainter(
        text: textSpan,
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
