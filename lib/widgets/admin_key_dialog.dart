import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';

import '../config.dart';
import '../providers/auth_provider.dart';
import '../services/admin_auth_service.dart';
import 'tactile_glass_widgets.dart';

/// A premium glassmorphic dialog asking for the admin access key.
/// Blurs the background, supports a password field, and shakes on error.
class AdminKeyDialog extends StatefulWidget {
  const AdminKeyDialog({Key? key}) : super(key: key);

  /// Helper method to show the dialog with a smooth scale-fade transition.
  static Future<void> show(BuildContext context) {
    return showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'AdminKeyDialog',
      barrierColor: Colors.black.withOpacity(0.4),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return const AdminKeyDialog();
      },
      transitionBuilder: (context, anim1, anim2, child) {
        final curve = CurvedAnimation(parent: anim1, curve: Curves.easeOutBack);
        return ScaleTransition(
          scale: curve,
          child: FadeTransition(
            opacity: anim1,
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<AdminKeyDialog> createState() => _AdminKeyDialogState();
}

class _AdminKeyDialogState extends State<AdminKeyDialog> with SingleTickerProviderStateMixin {
  final _keyController = TextEditingController();
  late AnimationController _shakeController;
  bool _obscureText = true;
  bool _isLoading = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    // Shaking motion controller
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
  }

  @override
  void dispose() {
    _keyController.dispose();
    _shakeController.dispose();
    super.dispose();
  }

  void _verifyKey() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final enteredKey = _keyController.text;
    
    // Call modular validation service
    final isValid = await AdminAuthService.validateKey(enteredKey);

    if (isValid) {
      if (!mounted) return;
      
      // Perform under-the-hood admin session authentication
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      final success = await authProvider.loginAsAdmin();
      
      if (!mounted) return;
      if (success) {
        // Dismiss dialog. The main.dart AuthGate listens reactively to AuthProvider
        // and routes to AdminDashboard immediately.
        // TO CHANGE THE ADMIN DESTINATION ROUTE:
        // Go to lib/main.dart line 183 inside `AuthGate.build`.
        Navigator.of(context).pop();
      } else {
        setState(() {
          _isLoading = false;
          _errorMessage = authProvider.errorMessage ?? 'Invalid request';
        });
        _shakeController.forward(from: 0.0);
      }
    } else {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        // Generic error message to protect admin existence detection
        _errorMessage = 'Invalid request';
      });
      // Trigger the horizontal shake animation
      _shakeController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Center(
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: SingleChildScrollView(
          child: ShakeWidget(
            controller: _shakeController,
            child: Dialog(
              backgroundColor: Colors.transparent,
              elevation: 0,
              insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
              child: Container(
                width: double.infinity,
                constraints: const BoxConstraints(maxWidth: 400),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: isDark 
                      ? const Color(0xE61B1E30) // Glassy Dark Surface (90% Opacity)
                      : const Color(0xE6FFFFFF), // Glassy Light Surface (90% Opacity)
                  borderRadius: BorderRadius.circular(32),
                  border: Border.all(
                    color: isDark 
                        ? Colors.white.withOpacity(0.08) 
                        : Colors.black.withOpacity(0.05),
                    width: 1.5,
                  ),
                  boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Security Icon
                    Center(
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: AppConfig.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.security,
                          color: AppConfig.primaryColor,
                          size: 32,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    // Dialog Title
                    Center(
                      child: Text(
                        'Enter Admin Access Key',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    
                    // Informational Subtitle
                    Center(
                      child: Text(
                        'This request is logged and monitored.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: isDark ? AppConfig.textMuted : Colors.grey[600],
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    
                    // Secure Input Field (uses Neumorphic TactileInput theme styling)
                    TactileInput(
                      labelText: 'Access Key',
                      hintText: '••••••••',
                      prefixIcon: Icons.vpn_key_outlined,
                      obscureText: _obscureText,
                      controller: _keyController,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureText ? Icons.visibility_off : Icons.visibility,
                          color: AppConfig.primaryColor,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureText = !_obscureText;
                          });
                        },
                      ),
                    ),
                    
                    // Error Warning
                    if (_errorMessage != null) ...[
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          const Icon(Icons.error_outline, color: AppConfig.dangerColor, size: 16),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.dangerColor,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                    
                    // Action triggers
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: _isLoading ? null : () => Navigator.of(context).pop(),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(9999),
                              ),
                            ),
                            child: Text(
                              'Cancel',
                              style: GoogleFonts.plusJakartaSans(
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TactileButton(
                            text: 'Verify',
                            isLoading: _isLoading,
                            onPressed: _verifyKey,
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
}

/// A custom widget that oscillates horizontally when its controller is triggered.
class ShakeWidget extends StatefulWidget {
  final Widget child;
  final AnimationController controller;

  const ShakeWidget({
    Key? key,
    required this.child,
    required this.controller,
  }) : super(key: key);

  @override
  State<ShakeWidget> createState() => _ShakeWidgetState();
}

class _ShakeWidgetState extends State<ShakeWidget> {
  late Animation<double> _offsetAnimation;

  @override
  void initState() {
    super.initState();
    // Translate left/right rapidly back to center
    _offsetAnimation = TweenSequence<double>([
      TweenSequenceItem(tween: Tween<double>(begin: 0.0, end: 12.0), weight: 1),
      TweenSequenceItem(tween: Tween<double>(begin: 12.0, end: -12.0), weight: 2),
      TweenSequenceItem(tween: Tween<double>(begin: -12.0, end: 9.0), weight: 2),
      TweenSequenceItem(tween: Tween<double>(begin: 9.0, end: -9.0), weight: 2),
      TweenSequenceItem(tween: Tween<double>(begin: -9.0, end: 4.0), weight: 2),
      TweenSequenceItem(tween: Tween<double>(begin: 4.0, end: 0.0), weight: 1),
    ]).animate(CurvedAnimation(
      parent: widget.controller,
      curve: Curves.easeInOut,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _offsetAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_offsetAnimation.value, 0),
          child: child,
        );
      },
      child: widget.child,
    );
  }
}
