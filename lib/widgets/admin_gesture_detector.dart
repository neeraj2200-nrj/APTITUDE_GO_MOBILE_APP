import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A wrapper widget that detects a secret sequence of swipe gestures.
/// Primarily used over the AppLogo on the Sign In page.
class AdminGestureDetector extends StatefulWidget {
  final Widget child;
  final VoidCallback onSequenceComplete;

  const AdminGestureDetector({
    Key? key,
    required this.child,
    required this.onSequenceComplete,
  }) : super(key: key);

  @override
  State<AdminGestureDetector> createState() => _AdminGestureDetectorState();
}

class _AdminGestureDetectorState extends State<AdminGestureDetector> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  Offset _startPosition = Offset.zero;
  bool _swipeRegistered = false;

  /// TO CHANGE THE GESTURE SEQUENCE:
  /// Simply update this ordered array. Valid directions are: 'left', 'right', 'up', 'down'.
  final List<String> _targetSequence = const [
    'left',
    'left',
    'right',
    'right',
    'up',
    'down',
  ];

  int _currentStep = 0;

  @override
  void initState() {
    super.initState();
    // Micro-animation controller for scaling down/up on correct swipe
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 120),
    );
    _scaleAnimation = Tween<double>(begin: 1.0, end: 0.90).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeInOut,
      ),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Triggers a light haptic tap and scales the logo down and back up.
  void _playSuccessFeedback() {
    HapticFeedback.lightImpact();
    _animationController.forward().then((_) {
      _animationController.reverse();
    });
  }

  /// Handles each recognized swipe gesture.
  void _handleSwipe(String direction) {
    final expected = _targetSequence[_currentStep];
    
    if (direction == expected) {
      _currentStep++;
      _playSuccessFeedback();
      
      // If sequence is fully matched, reset and launch key dialog
      if (_currentStep == _targetSequence.length) {
        _currentStep = 0;
        widget.onSequenceComplete();
      }
    } else {
      // Wrong swipe, reset sequence.
      _currentStep = 0;
      
      // Forgiving entry: if the wrong swipe matches the first expected swipe,
      // count it as the first step of a new sequence instead of dropping it.
      if (direction == _targetSequence[0]) {
        _currentStep = 1;
        _playSuccessFeedback();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanStart: (details) {
        _startPosition = details.localPosition;
        _swipeRegistered = false;
      },
      onPanUpdate: (details) {
        if (_swipeRegistered) return;

        final dx = details.localPosition.dx - _startPosition.dx;
        final dy = details.localPosition.dy - _startPosition.dy;
        
        // Threshold in logical pixels to classify a swipe
        const double threshold = 25.0;

        if (dx.abs() > threshold || dy.abs() > threshold) {
          String direction;
          if (dx.abs() > dy.abs()) {
            direction = dx > 0 ? 'right' : 'left';
          } else {
            direction = dy > 0 ? 'down' : 'up';
          }
          
          _handleSwipe(direction);
          _swipeRegistered = true;
        }
      },
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: widget.child,
      ),
    );
  }
}
