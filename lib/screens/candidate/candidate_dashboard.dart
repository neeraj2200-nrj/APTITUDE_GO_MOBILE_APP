import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/stats_pill.dart';
import '../../widgets/aptix_floating_widget.dart';
import '../../widgets/tactile_glass_widgets.dart';

// Import sibling screens
import 'arena_home_screen.dart';
import 'practice_materials_screen.dart';
import '../store/store_screen.dart';
import '../recruiter/inbox_screen.dart';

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
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AuthProvider>(context, listen: false).fetchProfile();
    });
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [
      const CandidateProfileTab(),
      const ArenaHomeScreen(),
      const PracticeMaterialsTab(),
      const StoreScreen(),
      const InboxScreen(),
    ];

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        title: Text(
          'Aptitude GO',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.w800,
            color: AppConfig.primaryColor,
            letterSpacing: -0.5,
          ),
        ),
        actions: [
          const StatsPill(),
          const SizedBox(width: 8),
          IconButton(
            onPressed: () {
              Provider.of<AuthProvider>(context, listen: false).logout();
            },
            icon: Icon(Icons.logout, color: isDark ? AppConfig.textLight : AppConfig.textDark),
          ),
          const SizedBox(width: 8),
        ],
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: Stack(
        children: [
          // Background Ethereal Paint
          Positioned.fill(
            child: CustomPaint(
              painter: EtherealPainter(isDark: isDark),
            ),
          ),
          children[_currentIndex],
          const AptixFloatingWidget(),
        ],
      ),
      bottomNavigationBar: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 20),
        child: GlassCard(
          radius: 9999, // Pill-shaped floating nav bar
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Expanded(
                child: AnimatedNavItem(
                  key: const ValueKey('profile'),
                  isSelected: _currentIndex == 0,
                  outlineIcon: Icons.person_outline,
                  filledIcon: Icons.person,
                  label: 'Profile',
                  onTap: () => setState(() => _currentIndex = 0),
                ),
              ),
              Expanded(
                child: AnimatedNavItem(
                  key: const ValueKey('arena'),
                  isSelected: _currentIndex == 1,
                  outlineIcon: Icons.sports_esports_outlined,
                  filledIcon: Icons.sports_esports,
                  label: 'Arena',
                  onTap: () => setState(() => _currentIndex = 1),
                ),
              ),
              Expanded(
                child: AnimatedNavItem(
                  key: const ValueKey('materials'),
                  isSelected: _currentIndex == 2,
                  outlineIcon: Icons.menu_book_outlined,
                  filledIcon: Icons.menu_book,
                  label: 'Materials',
                  onTap: () => setState(() => _currentIndex = 2),
                ),
              ),
              Expanded(
                child: AnimatedNavItem(
                  key: const ValueKey('store'),
                  isSelected: _currentIndex == 3,
                  outlineIcon: Icons.storefront_outlined,
                  filledIcon: Icons.storefront,
                  label: 'Store',
                  onTap: () => setState(() => _currentIndex = 3),
                ),
              ),
              Expanded(
                child: AnimatedNavItem(
                  key: const ValueKey('chat'),
                  isSelected: _currentIndex == 4,
                  outlineIcon: Icons.chat_bubble_outline,
                  filledIcon: Icons.chat_bubble,
                  label: 'Chat',
                  onTap: () => setState(() => _currentIndex = 4),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class AnimatedNavItem extends StatefulWidget {
  final bool isSelected;
  final IconData outlineIcon;
  final IconData filledIcon;
  final String label;
  final VoidCallback onTap;

  const AnimatedNavItem({
    Key? key,
    required this.isSelected,
    required this.outlineIcon,
    required this.filledIcon,
    required this.label,
    required this.onTap,
  }) : super(key: key);

  @override
  State<AnimatedNavItem> createState() => _AnimatedNavItemState();
}

class _AnimatedNavItemState extends State<AnimatedNavItem> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.25).chain(CurveTween(curve: Curves.easeOut)),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.25, end: 1.0).chain(CurveTween(curve: Curves.bounceOut)),
        weight: 50,
      ),
    ]).animate(_controller);

    if (widget.isSelected) {
      _controller.value = 1.0;
    }
  }

  @override
  void didUpdateWidget(covariant AnimatedNavItem oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.isSelected && !oldWidget.isSelected) {
      _controller.forward(from: 0.0);
    } else if (!widget.isSelected && oldWidget.isSelected) {
      _controller.value = 0.0;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ScaleTransition(
            scale: _scaleAnimation,
            child: Stack(
              alignment: Alignment.center,
              children: [
                AnimatedOpacity(
                  duration: const Duration(milliseconds: 200),
                  opacity: widget.isSelected ? 1.0 : 0.0,
                  child: Container(
                    width: 56,
                    height: 32,
                    decoration: BoxDecoration(
                      color: AppConfig.primaryColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.all(6),
                  child: Icon(
                    widget.isSelected ? widget.filledIcon : widget.outlineIcon,
                    color: widget.isSelected ? AppConfig.primaryColor : Colors.grey[500],
                    size: 24,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Text(
            widget.label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: widget.isSelected ? FontWeight.bold : FontWeight.w500,
              color: widget.isSelected ? AppConfig.primaryColor : Colors.grey[500],
            ),
          ),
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
  bool _animateChart = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        Future.delayed(const Duration(milliseconds: 150), () {
          if (mounted) {
            setState(() {
              _animateChart = true;
            });
          }
        });
      }
    });
  }

  @override
  void dispose() {
    _certTitleController.dispose();
    super.dispose();
  }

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
        backgroundColor: AppConfig.surfaceContainer,
        title: Text(
          'Enter Certificate Title',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
        ),
        content: TactileInput(
          labelText: 'Certificate Title',
          hintText: 'e.g. AWS Certified Practitioner',
          controller: _certTitleController,
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _certTitleController.clear();
            },
            child: Text('Cancel', style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted)),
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
            child: Text(
              'Upload',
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
      onRefresh: () => Provider.of<AuthProvider>(context, listen: false).fetchProfile(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
        child: Consumer<AuthProvider>(
          builder: (context, auth, child) {
            final user = auth.currentUser;
            if (user == null) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(40.0),
                  child: CircularProgressIndicator(),
                ),
              );
            }

            final frameEquipped = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 2);
            final badgeEquipped = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 3);
            final progress = (user.exp % 100) / 100.0;

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Avatar + Level card (Glass Card)
                Container(
                  decoration: badgeEquipped
                      ? BoxDecoration(
                          borderRadius: BorderRadius.circular(32),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF8A2BE2).withOpacity(0.35),
                              blurRadius: 24,
                              spreadRadius: 3,
                            ),
                          ],
                        )
                      : null,
                  child: GlassCard(
                    padding: const EdgeInsets.all(20),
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
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 28,
                                      color: Colors.white,
                                      fontWeight: FontWeight.bold,
                                    ),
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
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 22,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.interestedField.isNotEmpty ? user.interestedField : 'Dream Job: Not set',
                              style: GoogleFonts.plusJakartaSans(
                                color: isDark ? AppConfig.textMuted : Colors.grey[700],
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 12),
                            // XP Progress bar
                            Row(
                              children: [
                                Text(
                                  'LVL ${user.level}',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 11,
                                    color: AppConfig.primaryColor,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(10),
                                    child: TweenAnimationBuilder<double>(
                                      tween: Tween<double>(begin: 0.0, end: progress),
                                      duration: const Duration(milliseconds: 1200),
                                      curve: Curves.easeOutCubic,
                                      builder: (context, value, child) {
                                        return LinearProgressIndicator(
                                          value: value,
                                          backgroundColor: isDark ? Colors.white12 : Colors.grey[300],
                                          valueColor: const AlwaysStoppedAnimation<Color>(AppConfig.primaryColor),
                                          minHeight: 8,
                                        );
                                      },
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '${user.exp % 100}/100 XP',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                ),
                
                const SizedBox(height: 24),
                
                // Analytics / Recent Scores Graph
                if (auth.chartScores.isNotEmpty) ...[
                  Text(
                    'Practice History',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  GlassCard(
                    height: 200,
                    padding: const EdgeInsets.fromLTRB(10, 24, 24, 10),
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
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 9,
                                        fontWeight: FontWeight.w600,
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
                              (i) => FlSpot(i.toDouble(), _animateChart ? auth.chartScores[i].toDouble() : 0.0),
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
                                  AppConfig.primaryColor.withOpacity(0.25),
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
                      duration: const Duration(milliseconds: 1000),
                      curve: Curves.easeOutCubic,
                    ),
                  ),
                  const SizedBox(height: 24),
                ],

                // Category metrics
                if (auth.categoryStats.isNotEmpty) ...[
                  Text(
                    'Performance By Category',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...auth.categoryStats.map((stat) => TactileCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    radius: 16,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            stat['category_name'] ?? 'General',
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: isDark ? AppConfig.textLight : AppConfig.textDark,
                            ),
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'Score: ${stat['avg_score']}/10',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                color: AppConfig.primaryColor,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Attempts: ${stat['count']}',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 11,
                                color: AppConfig.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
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
                    Text(
                      'My Certificates',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _uploadCertificate,
                      icon: const Icon(Icons.add, size: 18, color: AppConfig.primaryColor),
                      label: Text(
                        'Add New',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          color: AppConfig.primaryColor,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                if (auth.certificates.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'No certificates uploaded yet.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppConfig.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                else
                  ...auth.certificates.map((cert) => TactileCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(16),
                    radius: 16,
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: AppConfig.primaryColor.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.card_membership, color: AppConfig.primaryColor, size: 24),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                cert['title'] ?? '',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Uploaded on ${cert['uploaded_at']}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 11,
                                  color: AppConfig.textMuted,
                                  fontWeight: FontWeight.w500,
                                ),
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
                
                const SizedBox(height: 80), // Safe spacing for floating bottom bar
              ],
            );
          },
        ),
      ),
    );
  }
}
