import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/stats_pill.dart';
import '../../widgets/aptix_floating_widget.dart';
import '../../widgets/gradient_button.dart';

// Import sibling screens
import 'arena_home_screen.dart';
import 'practice_dashboard.dart';
import 'practice_pdfs_screen.dart';
import '../store/store_screen.dart';
import '../recruiter/inbox_screen.dart';
import 'events_list_screen.dart';

class CandidateDashboard extends StatefulWidget {
  const CandidateDashboard({Key? key}) : super(key: key);

  @override
  State<CandidateDashboard> createState() => _CandidateDashboardState();
}

class _CandidateDashboardState extends State<CandidateDashboard> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    // Fetch profile and data on start
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AuthProvider>(context, listen: false).fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [
      const CandidateProfileTab(),
      const ArenaHomeScreen(),
      const PracticePdfsTab(),
      const StoreScreen(),
      const InboxScreen(),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Aptitude GO', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.w900)),
        actions: [
          const StatsPill(),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
            icon: const Icon(Icons.logout),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
        elevation: 0,
      ),
      body: Stack(
        children: [
          children[_currentIndex],
          const AptixFloatingWidget(),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) {
          setState(() {
            _currentIndex = index;
          });
        },
        type: BottomNavigationBarType.fixed,
        selectedItemColor: AppConfig.primaryColor,
        unselectedItemColor: isDark ? Colors.grey[500] : Colors.grey[600],
        backgroundColor: isDark ? AppConfig.cardDark : Colors.white,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Profile'),
          BottomNavigationBarItem(icon: Icon(Icons.sports_esports_outlined), label: 'Arena'),
          BottomNavigationBarItem(icon: Icon(Icons.picture_as_pdf_outlined), label: 'PDFs'),
          BottomNavigationBarItem(icon: Icon(Icons.storefront_outlined), label: 'Store'),
          BottomNavigationBarItem(icon: Icon(Icons.chat_bubble_outline), label: 'Chat'),
        ],
      ),
    );
  }
}

// ── PROFILE TAB CONTENT ──

class CandidateProfileTab extends StatefulWidget {
  const CandidateProfileTab({Key? key}) : super(key: key);

  @override
  State<CandidateProfileTab> createState() => _CandidateProfileTabState();
}

class _CandidateProfileTabState extends State<CandidateProfileTab> {
  final _certTitleController = TextEditingController();

  void _uploadCertificate() async {
    FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'png', 'jpg', 'jpeg'],
    );

    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final bytes = await file.readAsBytes();
      final filename = result.files.single.name;
      
      if (!mounted) return;
      _showUploadDialog(bytes, filename);
    }
  }

  void _showUploadDialog(List<int> bytes, String filename) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Enter Certificate Title', style: TextStyle(fontFamily: 'Outfit')),
        content: TextField(
          controller: _certTitleController,
          decoration: const InputDecoration(
            hintText: 'e.g. AWS Certified Practitioner',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () async {
              final title = _certTitleController.text.trim();
              if (title.isNotEmpty) {
                Navigator.pop(context);
                final auth = Provider.of<AuthProvider>(context, listen: false);
                final ok = await auth.uploadCertificate(title, bytes, filename);
                if (mounted && !ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(auth.errorMessage ?? 'Upload failed')),
                  );
                }
                _certTitleController.clear();
              }
            },
            child: const Text('Upload'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return RefreshIndicator(
      onRefresh: () => Provider.of<AuthProvider>(context, listen: false).fetchProfile(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20),
        child: Consumer<AuthProvider>(
          builder: (context, auth, child) {
            final user = auth.currentUser;
            if (user == null) {
              return const Center(child: CircularProgressIndicator());
            }

            final frameEquipped = auth.inventory.any((item) => item['is_equipped'] == true && item['name'] == 'Golden Frame');
            final progress = (user.exp % 100) / 100.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Avatar + Level card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppConfig.glassmorphicBox(isDark: isDark),
                  child: Row(
                    children: [
                      // Avatar frame
                      Container(
                        padding: EdgeInsets.all(frameEquipped ? 4 : 0),
                        decoration: frameEquipped
                            ? const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppConfig.accentGradient,
                              )
                            : null,
                        child: CircleAvatar(
                          radius: 36,
                          backgroundColor: AppConfig.primaryColor,
                          backgroundImage: user.avatarUrl != null ? NetworkImage(user.avatarUrl!) : null,
                          child: user.avatarUrl == null
                              ? Text(
                                  user.username[0].toUpperCase(),
                                  style: const TextStyle(fontSize: 28, color: Colors.white, fontWeight: FontWeight.bold),
                                )
                              : null,
                        ),
                      ),
                      const SizedBox(width: 20),
                      // Info
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.username,
                              style: const TextStyle(fontFamily: 'Outfit', fontSize: 22, fontWeight: FontWeight.bold),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.interestedField.isNotEmpty ? user.interestedField : 'Dream Job: Not set',
                              style: TextStyle(color: isDark ? AppConfig.textMuted : Colors.grey[700], fontSize: 13),
                            ),
                            const SizedBox(height: 12),
                            // XP Progress bar
                            Row(
                              children: [
                                Text('LVL ${user.level}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: LinearProgressIndicator(
                                      value: progress,
                                      backgroundColor: isDark ? Colors.grey[800] : Colors.grey[300],
                                      valueColor: const AlwaysStoppedAnimation<Color>(AppConfig.primaryColor),
                                      minHeight: 8,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text('${user.exp % 100}/100 XP', style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const SizedBox(height: 20),
                
                // Analytics / Recent Scores Graph
                if (auth.chartScores.isNotEmpty) ...[
                  const Text(
                    'Practice History',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    height: 200,
                    padding: const EdgeInsets.fromLTRB(10, 24, 24, 10),
                    decoration: AppConfig.glassmorphicBox(isDark: isDark),
                    child: LineChart(
                      LineChartData(
                        gridData: const FlGridData(show: false),
                        titlesData: FlTitlesData(
                          rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, meta) {
                                int idx = val.toInt();
                                if (idx >= 0 && idx < auth.chartDates.length) {
                                  return Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Text(
                                      auth.chartDates[idx],
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: isDark ? AppConfig.textMuted : Colors.grey[600],
                                      ),
                                    ),
                                  );
                                }
                                return const SizedBox.shrink();
                              },
                            ),
                          ),
                        ),
                        borderData: FlBorderData(show: false),
                        lineBarsData: [
                          LineChartBarData(
                            spots: List.generate(
                              auth.chartScores.length,
                              (i) => FlSpot(i.toDouble(), auth.chartScores[i].toDouble()),
                            ),
                            isCurved: true,
                            gradient: AppConfig.primaryGradient,
                            barWidth: 4,
                            isStrokeCapRound: true,
                            dotData: const FlDotData(show: true),
                            belowBarData: BarAreaData(
                              show: true,
                              gradient: LinearGradient(
                                colors: [
                                  AppConfig.primaryColor.withOpacity(0.2),
                                  AppConfig.primaryLightColor.withOpacity(0.0),
                                ],
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                              ),
                            ),
                          ),
                        ],
                        minY: 0,
                        maxY: 10,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Category metrics
                if (auth.categoryStats.isNotEmpty) ...[
                  const Text(
                    'Performance By Category',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ...auth.categoryStats.map((stat) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(14),
                    decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 12),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            stat['category_name'] ?? 'General',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Score: ${stat['avg_score']}/10',
                              style: const TextStyle(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                            ),
                            Text(
                              'Attempts: ${stat['count']}',
                              style: const TextStyle(fontSize: 11, color: AppConfig.textMuted),
                            ),
                          ],
                        ),
                      ],
                    ),
                  )).toList(),
                  const SizedBox(height: 24),
                ],

                // Certificates Card
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'My Certificates',
                      style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      onPressed: _uploadCertificate,
                      icon: const Icon(Icons.add, size: 18),
                      label: const Text('Add', style: TextStyle(fontWeight: FontWeight.bold)),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                if (auth.certificates.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(24),
                    decoration: AppConfig.glassmorphicBox(isDark: isDark),
                    child: const Center(
                      child: Text(
                        'No certificates uploaded yet.',
                        style: TextStyle(color: AppConfig.textMuted),
                      ),
                    ),
                  )
                else
                  ...auth.certificates.map((cert) => Container(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 12),
                    child: Row(
                      children: [
                        const Icon(Icons.card_membership, color: AppConfig.primaryColor, size: 30),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cert['title'] ?? '',
                                style: const TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Text(
                                'Uploaded on ${cert['uploaded_at']}',
                                style: const TextStyle(fontSize: 11, color: AppConfig.textMuted),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          onPressed: () async {
                            final ok = await auth.deleteCertificate(cert['id']);
                            if (mounted && !ok) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Failed to delete certificate')),
                              );
                            }
                          },
                          icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
                        ),
                      ],
                    ),
                  )).toList(),
                
                const SizedBox(height: 50),
              ],
            );
          },
        ),
      ),
    );
  }
}
