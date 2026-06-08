import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import '../../widgets/admin_gesture_detector.dart';
import '../../widgets/admin_key_dialog.dart';
import 'role_selection_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  final _serverUrlController = TextEditingController(text: AppConfig.baseUrl);
  
  bool _obscurePassword = true;
  bool _showServerConfig = false;

  @override
  void initState() {
    super.initState();
    _serverUrlController.addListener(_onUrlChanged);
  }

  @override
  void dispose() {
    _serverUrlController.removeListener(_onUrlChanged);
    _usernameController.dispose();
    _passwordController.dispose();
    _serverUrlController.dispose();
    super.dispose();
  }

  void _onUrlChanged() {
    if (mounted) {
      Provider.of<AuthProvider>(context, listen: false)
          .setBaseUrl(_serverUrlController.text.trim());
    }
  }

  void _submit() async {
    if (!_formKey.currentState!.validate()) return;

    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    
    // Save base URL first
    authProvider.setBaseUrl(_serverUrlController.text.trim());

    final success = await authProvider.login(
      _usernameController.text.trim(),
      _passwordController.text,
    );

    if (success) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Logged in successfully!')),
        );
      }
    } else {
      if (mounted) {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppConfig.surfaceContainer,
            title: Text(
              'Login Failed',
              style: GoogleFonts.plusJakartaSans(
                fontWeight: FontWeight.bold,
                color: AppConfig.textDark,
              ),
            ),
            content: Text(
              authProvider.errorMessage ?? 'Unknown error occurred',
              style: GoogleFonts.plusJakartaSans(color: AppConfig.textDark),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(
                  'OK',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    color: AppConfig.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return EtherealBackground(
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Animated floating brand logo & title
                Center(
                  child: AdminGestureDetector(
                    onSequenceComplete: () {
                      AdminKeyDialog.show(context);
                    },
                    child: const AppLogo(size: 110),
                  ),
                ),
                const SizedBox(height: 16),
                Center(
                  child: Text(
                    'Aptitude GO!',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 32,
                      fontWeight: FontWeight.w800,
                      color: AppConfig.primaryColor,
                      letterSpacing: -0.5,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    'Level Up Your Journey',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 14,
                      fontWeight: FontWeight.w500,
                      color: isDark ? AppConfig.textMuted : Colors.grey[600],
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                
                // Glassmorphic Card containing Form
                GlassCard(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Welcome Back',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Secure access to your game analytics and profile.',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          color: isDark ? Colors.white60 : Colors.black54,
                        ),
                      ),
                      const SizedBox(height: 24),
                      
                      // Username / Email field
                      TactileInput(
                        labelText: 'Username or Email',
                        hintText: 'Enter your handle',
                        prefixIcon: Icons.person_outline,
                        controller: _usernameController,
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Please enter your username/email';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 18),
                      
                      // Password field
                      TactileInput(
                        labelText: 'Password',
                        hintText: '••••••••',
                        prefixIcon: Icons.lock_outline,
                        obscureText: _obscurePassword,
                        controller: _passwordController,
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword ? Icons.visibility_off : Icons.visibility,
                            color: AppConfig.primaryColor,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                        validator: (val) {
                          if (val == null || val.isEmpty) {
                            return 'Please enter your password';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      
                      // Login Button
                      Consumer<AuthProvider>(
                        builder: (context, auth, child) {
                          return TactileButton(
                            text: 'Sign In',
                            isLoading: auth.isLoading,
                            onPressed: _submit,
                            icon: Icons.trending_flat,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 28),
                
                // Register Switcher
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      "Don't have an account? ",
                      style: GoogleFonts.plusJakartaSans(
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    GestureDetector(
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const RoleSelectionScreen()),
                        );
                      },
                      child: Text(
                        'Register Now',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppConfig.primaryColor,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                
                const SizedBox(height: 16),
                
                // Server Config Expandable
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      setState(() {
                        _showServerConfig = !_showServerConfig;
                      });
                    },
                    icon: const Icon(Icons.settings, size: 16, color: AppConfig.textMuted),
                    label: Text(
                      'Configure Connection Settings',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppConfig.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
                
                if (_showServerConfig) ...[
                  const SizedBox(height: 12),
                  GlassCard(
                    padding: const EdgeInsets.all(16),
                    radius: 20,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TactileInput(
                          labelText: 'Django Server URL',
                          hintText: 'e.g. http://10.0.2.2:8000',
                          controller: _serverUrlController,
                        ),
                        const SizedBox(height: 8),
                        Padding(
                          padding: const EdgeInsets.only(left: 10.0),
                          child: Text(
                            'Emulator: http://10.0.2.2:8000. Real device: use your PC\'s IP.',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 11,
                              color: AppConfig.textMuted,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ]
              ],
            ),
          ),
        ),
      ),
    );
  }
}
