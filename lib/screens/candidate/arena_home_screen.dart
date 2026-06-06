import 'package:flutter/material.dart';
import '../../config.dart';
import 'practice_dashboard.dart';
import 'events_list_screen.dart';

class ArenaHomeScreen extends StatelessWidget {
  const ArenaHomeScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          const SizedBox(height: 10),
          Center(
            child: ShaderMask(
              shaderCallback: (bounds) => AppConfig.primaryGradient.createShader(bounds),
              child: const Text(
                'Game Arena',
                style: TextStyle(
                  fontFamily: 'Outfit',
                  fontSize: 32,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          const Center(
            child: Text(
              'Choose your battleground and prove your skills.',
              style: TextStyle(color: AppConfig.textMuted, fontSize: 14),
            ),
          ),
          const SizedBox(height: 28),

          // Modes Grid/List
          _buildModeCard(
            context: context,
            icon: '🎯',
            title: 'Solo Practice',
            description: 'Hone your skills against the clock. Earn XP and coins at your own pace.',
            buttonText: 'Enter Arena',
            isDark: isDark,
            gradient: const LinearGradient(
              colors: [Color(0xFFE0E7FF), Color(0xFFFAE8FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            darkGradient: LinearGradient(
              colors: [const Color(0xFF4F46E5).withOpacity(0.2), const Color(0xFF7C3AED).withOpacity(0.2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PracticeDashboardScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _buildModeCard(
            context: context,
            icon: '📅',
            title: 'Special Events',
            description: 'Join live aptitude challenges hosted by top recruiters. Prove your mettle.',
            buttonText: 'Explore Events',
            isDark: isDark,
            badgeText: 'NEW',
            badgeColor: const Color(0xFFEF4444),
            gradient: const LinearGradient(
              colors: [Color(0xFFFECACA), Color(0xFFBFDBFE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            darkGradient: LinearGradient(
              colors: [const Color(0xFFEF4444).withOpacity(0.2), const Color(0xFF3B82F6).withOpacity(0.2)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EventsListScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          _buildModeCard(
            context: context,
            icon: '⚔️',
            title: 'VS Online',
            description: 'Challenge other players in real-time 1v1 matchmaking battles. Winner takes all.',
            buttonText: 'Locked',
            isDark: isDark,
            badgeText: 'LIVE',
            badgeColor: AppConfig.accentColor,
            isDisabled: true,
            gradient: const LinearGradient(
              colors: [Color(0xFFFEF3C7), Color(0xFFFFEDD5)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            darkGradient: LinearGradient(
              colors: [const Color(0xFFD97706).withOpacity(0.1), const Color(0xFFF59E0B).withOpacity(0.1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onPressed: () {},
          ),
          const SizedBox(height: 16),

          _buildModeCard(
            context: context,
            icon: '🏆',
            title: 'Tournament',
            description: 'Compete in massive daily events for exclusive rewards and leaderboard fame.',
            buttonText: 'Locked',
            isDark: isDark,
            badgeText: 'SOON',
            badgeColor: Colors.black,
            isDisabled: true,
            gradient: const LinearGradient(
              colors: [Color(0xFFDCFCE7), Color(0xFFECFCCB)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            darkGradient: LinearGradient(
              colors: [const Color(0xFF059669).withOpacity(0.1), const Color(0xFF10B850).withOpacity(0.1)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onPressed: () {},
          ),
          const SizedBox(height: 40),
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required String icon,
    required String title,
    required String description,
    required String buttonText,
    required bool isDark,
    required Gradient gradient,
    required Gradient darkGradient,
    required VoidCallback onPressed,
    String? badgeText,
    Color? badgeColor,
    bool isDisabled = false,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: isDark ? AppConfig.cardDark : Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isDark ? Colors.white12 : Colors.black12,
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(isDark ? 0.3 : 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Visual Section
          Container(
            height: 120,
            decoration: BoxDecoration(
              gradient: isDark ? darkGradient : gradient,
            ),
            child: Stack(
              children: [
                Center(
                  child: Text(
                    icon,
                    style: const TextStyle(fontSize: 54),
                  ),
                ),
                if (badgeText != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDisabled ? Colors.grey[700] : badgeColor,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        badgeText,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Content Section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? Colors.white : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppConfig.textMuted,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  height: 44,
                  child: ElevatedButton(
                    onPressed: isDisabled ? null : onPressed,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: isDisabled
                          ? Colors.grey[400]
                          : (title == 'VS Online' ? AppConfig.accentColor : AppConfig.primaryColor),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      buttonText,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
