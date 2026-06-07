import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../config.dart';

/// Ethereal Background with blurred radial gradients matching the Stitch UI design.
class EtherealBackground extends StatelessWidget {
  final Widget child;

  const EtherealBackground({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: EtherealPainter(isDark: isDark),
            ),
          ),
          SafeArea(child: child),
        ],
      ),
    );
  }
}

class EtherealPainter extends CustomPainter {
  final bool isDark;

  EtherealPainter({required this.isDark});

  @override
  void paint(Canvas canvas, Size size) {
    // Fill background with solid color to support uniform light source neumorphic highlights
    final paint = Paint()..color = isDark ? AppConfig.bgDark : AppConfig.bgLight;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Frosted Glassmorphic container replaced with Neumorphic TactileCard.
class GlassCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;

  const GlassCard({
    Key? key,
    required this.child,
    this.radius = 32.0, // Default to 32.0 (matches design system card spec)
    this.padding,
    this.margin,
    this.width,
    this.height,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return TactileCard(
      radius: radius,
      padding: padding,
      margin: margin,
      width: width,
      height: height,
      child: child,
    );
  }
}

/// Neumorphic Raised Card surface.
class TactileCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final double? width;
  final double? height;
  final Color? color;

  const TactileCard({
    Key? key,
    required this.child,
    this.radius = 32.0, // Default to 32.0 (matches design system card spec)
    this.padding,
    this.margin,
    this.width,
    this.height,
    this.color,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: width,
      height: height,
      margin: margin,
      padding: padding ?? const EdgeInsets.all(18.0),
      decoration: BoxDecoration(
        color: color ?? (isDark ? const Color(0xFF1B1E30) : const Color(0xFFF0F2F8)),
        borderRadius: BorderRadius.circular(radius),
        boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
      ),
      child: child,
    );
  }
}

/// Neumorphic Recessed Input Field.
class TactileInput extends StatelessWidget {
  final String labelText;
  final String? hintText;
  final IconData? prefixIcon;
  final Widget? suffixIcon;
  final bool obscureText;
  final TextEditingController? controller;
  final String? Function(String?)? validator;
  final TextInputType keyboardType;
  final void Function(String)? onChanged;
  final int maxLines;

  const TactileInput({
    Key? key,
    required this.labelText,
    this.hintText,
    this.prefixIcon,
    this.suffixIcon,
    this.obscureText = false,
    this.controller,
    this.validator,
    this.keyboardType = TextInputType.text,
    this.onChanged,
    this.maxLines = 1,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final double radius = maxLines > 1 ? 16 : 9999;
    final borderRadius = maxLines > 1 ? BorderRadius.circular(16) : BorderRadius.circular(9999);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 10.0, bottom: 6.0),
          child: Text(
            labelText,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: AppConfig.primaryColor,
              letterSpacing: 0.5,
            ),
          ),
        ),
        Container(
          decoration: AppConfig.neumorphicRecessedDecoration(isDark: isDark, radius: radius),
          child: TextFormField(
            controller: controller,
            obscureText: obscureText,
            validator: validator,
            keyboardType: keyboardType,
            onChanged: onChanged,
            maxLines: maxLines,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 15,
              color: isDark ? AppConfig.textLight : AppConfig.textDark,
            ),
            decoration: InputDecoration(
              filled: false,
              fillColor: Colors.transparent,
              hintText: hintText,
              hintStyle: GoogleFonts.plusJakartaSans(
                color: isDark ? Colors.white30 : Colors.black38,
                fontSize: 14,
              ),
              prefixIcon: prefixIcon != null
                  ? Icon(prefixIcon, color: AppConfig.primaryColor, size: 20)
                  : null,
              suffixIcon: suffixIcon,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(color: AppConfig.primaryColor, width: 1.5),
              ),
              errorBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(color: AppConfig.dangerColor, width: 1.5),
              ),
              focusedErrorBorder: OutlineInputBorder(
                borderRadius: borderRadius,
                borderSide: const BorderSide(color: AppConfig.dangerColor, width: 2.0),
              ),
              contentPadding: const EdgeInsets.symmetric(horizontal: 22, vertical: 16),
            ),
          ),
        ),
      ],
    );
  }
}

/// Pill Button matching the primary/secondary styling guidelines.
class TactileButton extends StatelessWidget {
  final String text;
  final VoidCallback? onPressed;
  final bool isPrimary;
  final bool isLoading;
  final IconData? icon;

  const TactileButton({
    Key? key,
    required this.text,
    required this.onPressed,
    this.isPrimary = true,
    this.isLoading = false,
    this.icon,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    if (isPrimary) {
      return Container(
        height: 56,
        decoration: BoxDecoration(
          gradient: onPressed != null ? AppConfig.primaryGradient : null,
          color: onPressed == null ? Colors.grey.withOpacity(0.3) : null,
          borderRadius: BorderRadius.circular(9999),
          boxShadow: onPressed != null
              ? [
                  BoxShadow(
                    color: AppConfig.primaryColor.withOpacity(isDark ? 0.3 : 0.4),
                    blurRadius: 16,
                    offset: const Offset(0, 8),
                  )
                ]
              : null,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9999),
            onTap: isLoading ? null : onPressed,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 2.5,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: Colors.white, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          text,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    } else {
      return Container(
        height: 56,
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF1B1E30) : Colors.white,
          borderRadius: BorderRadius.circular(9999),
          boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(9999),
            onTap: isLoading ? null : onPressed,
            child: Center(
              child: isLoading
                  ? const SizedBox(
                      width: 24,
                      height: 24,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(AppConfig.primaryColor),
                        strokeWidth: 2.5,
                      ),
                    )
                  : Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (icon != null) ...[
                          Icon(icon, color: AppConfig.primaryColor, size: 20),
                          const SizedBox(width: 8),
                        ],
                        Text(
                          text,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: AppConfig.primaryColor,
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ),
      );
    }
  }
}

/// Logo component utilizing the newly uploaded PNG brand logo inside a raised neumorphic circle.
class AppLogo extends StatelessWidget {
  final double size;

  const AppLogo({
    Key? key,
    this.size = 120.0,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDark ? const Color(0xFF1B1E30) : const Color(0xFFF0F2F8),
        boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
      ),
      padding: const EdgeInsets.all(16),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9999),
        child: Image.asset(
          'assets/images/aptix_logo.png',
          fit: BoxFit.contain,
        ),
      ),
    );
  }
}
