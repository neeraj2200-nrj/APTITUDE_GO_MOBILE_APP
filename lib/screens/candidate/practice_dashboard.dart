import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/practice_provider.dart';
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
    if (user.lives < 1) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('No Lives Remaining 💔', style: TextStyle(fontFamily: 'Outfit')),
          content: const Text(
            'Your lives are fully depleted. Go to the Store to buy a life refill using coins, or wait until tomorrow for a daily reset!',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      return;
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Start $name Test', style: const TextStyle(fontFamily: 'Outfit')),
        content: Text(
          'This test consists of 10 questions. Submitting this test will consume 1 life ❤️. You currently have ${user.lives} lives remaining. Ready?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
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
                  // Reload profile to update stats/lives
                  Provider.of<AuthProvider>(context, listen: false).fetchProfile();
                });
              } else if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Failed to load test questions: ${practice.errorMessage ?? "Unknown error"}')),
                );
              }
            },
            child: const Text('Let\'s Go!'),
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
            return const Center(child: CircularProgressIndicator());
          }

          final interests = auth.currentUser?.interestedField.toLowerCase() ?? '';

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Header card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: AppConfig.primaryGradient,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Practice Arena',
                        style: TextStyle(
                          fontFamily: 'Outfit',
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Deduct 1 life to take a 10-question practice test. Earn 10 coins and 20 XP for every correct answer!',
                        style: TextStyle(color: Colors.white70, fontSize: 13, height: 1.4),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                // Priority Categories (Core Aptitude matching user interest)
                const Text(
                  'Aptitude Categories',
                  style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                
                ...practice.generalCategories.map((cat) {
                  // Determine priority based on user interest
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
                  const Text(
                    'Company Tests',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...practice.companyCategories.map((cat) {
                    return _buildCategoryCard(cat, false, isDark, isCompany: true);
                  }).toList(),
                ],
                
                const SizedBox(height: 40),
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
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        title: Row(
          children: [
            Expanded(
              child: Text(
                cat.name,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
            if (isPriority)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  gradient: AppConfig.accentGradient,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.star, color: Colors.white, size: 10),
                    SizedBox(width: 2),
                    Text(
                      'Priority',
                      style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold),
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
            style: const TextStyle(fontSize: 12, color: AppConfig.textMuted),
          ),
        ),
        trailing: Container(
          decoration: BoxDecoration(
            color: isCompany ? AppConfig.accentColor.withOpacity(0.2) : AppConfig.primaryColor.withOpacity(0.2),
            shape: BoxShape.circle,
          ),
          padding: const EdgeInsets.all(8),
          child: Icon(
            Icons.play_arrow,
            color: isCompany ? AppConfig.accentColor : AppConfig.primaryColor,
            size: 20,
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
      appBar: AppBar(
        title: const Text('Solo Practice', style: TextStyle(fontFamily: 'Outfit')),
        backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
        elevation: 0,
      ),
      body: const PracticeDashboardTab(),
    );
  }
}
