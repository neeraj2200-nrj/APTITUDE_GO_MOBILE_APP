import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'test_interface_screen.dart';

class PracticeDashboardTab extends StatefulWidget {
  const PracticeDashboardTab({Key? key}) : super(key: key);

  @override
  State<PracticeDashboardTab> createState() => _PracticeDashboardTabState();
}

class _PracticeDashboardTabState extends State<PracticeDashboardTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PracticeProvider>(context, listen: false).fetchDashboard();
    });
  }

  void _confirmStartTest(String name, String slug) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.currentUser;

    if (user == null) return;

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

    if (!hasUnlimitedLives && user.lives < 1) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          backgroundColor: AppConfig.surfaceContainer,
          title: Text(
            'No Lives Remaining 💔',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
          ),
          content: Text(
            'Your lives are fully depleted. Go to the Store to buy a life refill using coins, or wait until tomorrow for a daily reset!',
            style: GoogleFonts.plusJakartaSans(color: AppConfig.textDark),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text(
                'OK',
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
              ),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppConfig.surfaceContainer,
        title: Text(
          'Start $name Test',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
        ),
        content: Text(
          hasUnlimitedLives
              ? 'This test consists of 10 questions. Submitting this test will not consume any lives since Unlimited Lives is currently active! Ready?'
              : 'This test consists of 10 questions. Submitting this test will consume 1 life ❤️. You currently have ${user.lives} lives remaining. Ready?',
          style: GoogleFonts.plusJakartaSans(color: AppConfig.textDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final practice = Provider.of<PracticeProvider>(context, listen: false);
              final ok = await practice.startTest(slug);
              if (mounted && ok) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const TestInterfaceScreen()),
                ).then((_) {
                  Provider.of<AuthProvider>(context, listen: false).fetchProfile();
                });
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to load test questions: ${practice.errorMessage ?? "Unknown error"}')),
                );
              }
            },
            child: Text(
              'Let\'s Go!',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<PracticeProvider>(context, listen: false).fetchDashboard(),
      child: Consumer2<PracticeProvider, AuthProvider>(
        builder: (context, practice, auth, child) {
          if (practice.isLoading && practice.generalCategories.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          final interests = auth.currentUser?.interestedField.toLowerCase() ?? '';

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppConfig.primaryGradient,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: AppConfig.primaryColor.withOpacity(0.3),
                        blurRadius: 15,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Practice Arena',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Deduct 1 life to take a 10-question practice test. Earn 10 coins and 20 XP for every correct answer!',
                        style: GoogleFonts.plusJakartaSans(color: Colors.white70, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 28),
                
                // General categories
                Text(
                  'Aptitude Categories',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                
                ...practice.generalCategories.map((cat) {
                  bool isPriority = false;
                  final slug = cat.slug;
                  if (anyKeywordMatch(interests, ['software', 'it', 'tech', 'data', 'developer', 'computer', 'engineer'])) {
                    isPriority = ['computer-fundamentals', 'programming-aptitude', 'debugging-and-code-logic', 'cognitive-ability'].contains(slug);
                  } else if (anyKeywordMatch(interests, ['management', 'mba', 'banking', 'business', 'finance', 'marketing', 'abroad'])) {
                    isPriority = ['quantitative-aptitude', 'logical-reasoning', 'verbal-ability', 'memory-and-attention', 'cognitive-ability'].contains(slug);
                  } else if (anyKeywordMatch(interests, ['civil', 'defense', 'railway', 'general', 'government'])) {
                    isPriority = ['general-aptitude', 'logical-reasoning', 'quantitative-aptitude', 'verbal-ability', 'memory-and-attention'].contains(slug);
                  }

                  return _buildCategoryCard(cat, isPriority, isDark);
                }).toList(),

                const SizedBox(height: 24),
                
                // Company Specific Categories
                if (practice.companyCategories.isNotEmpty) ...[
                  Text(
                    'Company Tests',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...practice.companyCategories.map((cat) {
                    return _buildCategoryCard(cat, false, isDark, isCompany: true);
                  }).toList(),
                ],
                
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
    );
  }

  bool anyKeywordMatch(String src, List<String> kws) {
    return kws.any((kw) => src.contains(kw));
  }

  Widget _buildCategoryCard(dynamic cat, bool isPriority, bool isDark, {bool isCompany = false}) {
    return TactileCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(4),
      radius: 30,
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Row(
          children: [
            Expanded(
              child: Text(
                cat.name,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
            ),
            if (isPriority)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  gradient: AppConfig.accentGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.star, color: Colors.white, size: 10),
                    const SizedBox(width: 2),
                    Text(
                      'Priority',
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
          ],
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 6.0),
          child: Text(
            cat.description.isNotEmpty ? cat.description : 'Test your ${cat.name} aptitude skills.',
            style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
          ),
        ),
        trailing: Container(
          decoration: BoxDecoration(
            color: isCompany ? AppConfig.accentColor.withOpacity(0.15) : AppConfig.primaryColor.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          padding: const EdgeInsets.all(8),
          child: Icon(
            Icons.play_arrow,
            color: isCompany ? AppConfig.accentColor : AppConfig.primaryColor,
            size: 22,
          ),
        ),
        onTap: () => _confirmStartTest(cat.name, cat.slug),
      ),
    );
  }
}

class PracticeDashboardScreen extends StatelessWidget {
  const PracticeDashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        title: Text(
          'Solo Practice',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? AppConfig.textLight : AppConfig.textDark),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: EtherealPainter(isDark: isDark),
            ),
          ),
          const PracticeDashboardTab(),
        ],
      ),
    );
  }
}
