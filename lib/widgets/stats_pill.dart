import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../config.dart';

class StatsPill extends StatelessWidget {
  const StatsPill({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, auth, child) {
        final user = auth.currentUser;
        if (user == null || user.isCompany || user.isSuperuser) {
          return const SizedBox.shrink();
        }

        final isDark = Theme.of(context).brightness == Brightness.dark;

        final String? unlimitedUntilStr = user.unlimitedLivesUntil;
        bool hasUnlimitedLives = false;
        if (unlimitedUntilStr != null) {
          try {
            final DateTime expiry = DateTime.parse(unlimitedUntilStr);
            if (expiry.isAfter(DateTime.now())) {
              hasUnlimitedLives = true;
            }
          } catch (_) {}
        }

        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: isDark ? const Color(0x1F29378C) : Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark ? const Color(0x1AFFFFFF) : const Color(0x1A000000),
              width: 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Lives
              Row(
                children: [
                  const Icon(
                    Icons.favorite_rounded,
                    color: Colors.redAccent,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    hasUnlimitedLives ? '∞' : '${user.lives}',
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: Colors.red,
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              // Separator
              Container(
                width: 1,
                height: 14,
                color: isDark ? const Color(0x33FFFFFF) : const Color(0x33000000),
              ),
              const SizedBox(width: 12),
              // Coins
              Row(
                children: [
                  const Icon(
                    Icons.monetization_on_rounded,
                    color: Colors.amber,
                    size: 16,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${user.coins}',
                    style: const TextStyle(
                      fontFamily: 'Outfit',
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                      color: AppConfig.accentColor,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
