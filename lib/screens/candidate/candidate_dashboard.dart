import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/stats_pill.dart';
import '../../widgets/aptix_floating_widget.dart';
import '../../widgets/tactile_glass_widgets.dart';

// Import sibling screens
import 'arena_home_screen.dart';
import 'candidate_jobs_tab.dart';
import '../store/store_screen.dart';
import '../recruiter/inbox_screen.dart';
import 'pdf_viewer_screen.dart';
import 'image_viewer_screen.dart';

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
      const CandidateJobsTab(),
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
          Positioned.fill(
            child: children[_currentIndex],
          ),
          const AptixFloatingWidget(),
          
          // Floating Translucent Bottom Navigation Bar Capsule
          Positioned(
            left: 16,
            right: 16,
            bottom: 20,
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(32),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isDark ? const Color(0xCC1B1E30) : const Color(0xCCF0F2F8),
                      borderRadius: BorderRadius.circular(32),
                      border: Border.all(
                        color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                        width: 1.5,
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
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
                            key: const ValueKey('jobs'),
                            isSelected: _currentIndex == 2,
                            outlineIcon: Icons.work_outline,
                            filledIcon: Icons.work,
                            label: 'Jobs',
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
              ),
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
  final _statusController = TextEditingController();
  final _orgController = TextEditingController();
  final _interestController = TextEditingController();
  final _linkedinController = TextEditingController();
  final _githubController = TextEditingController();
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
    _statusController.dispose();
    _orgController.dispose();
    _interestController.dispose();
    _linkedinController.dispose();
    _githubController.dispose();
    super.dispose();
  }

  void _uploadCertificate() async {
    FilePickerResult? result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['pdf', 'png', 'jpg', 'jpeg', 'PDF', 'PNG', 'JPG', 'JPEG'],
    );

    if (result != null) {
      final file = result.files.single;
      List<int>? bytes = file.bytes;
      if (bytes == null && file.path != null) {
        try {
          bytes = await File(file.path!).readAsBytes();
        } catch (e) {
          print('Error reading certificate file: $e');
        }
      }
      final filename = file.name;

      if (bytes != null) {
        if (!mounted) return;
        _showUploadDialog(bytes, filename);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Failed to read the selected file.')),
          );
        }
      }
    }
  }

  void _viewCertificate(Map<String, dynamic> cert) async {
    final String? fileUrl = cert['file_url'];
    if (fileUrl == null || fileUrl.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Invalid certificate file link.')),
      );
      return;
    }

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final File? file = await auth.getCertificateFile(fileUrl);

    if (!mounted) return;

    if (file == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Certificate file not found. If this was uploaded in an older version of the app, please delete and re-upload it.'),
          backgroundColor: Colors.redAccent,
        ),
      );
      return;
    }

    final bool isImage = cert['is_image'] ?? false;

    if (isImage) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ImageViewerScreen(
            title: cert['title'] ?? 'Certificate',
            imagePath: file.path,
          ),
        ),
      );
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => PDFViewerScreen(
            url: '',
            filename: '',
            title: cert['title'] ?? 'Certificate',
            localPath: file.path,
          ),
        ),
      );
    }
  }

  Widget _buildProfileDetailRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 16, color: AppConfig.primaryColor),
        const SizedBox(width: 8),
        Text(
          '$label: ',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: isDark ? AppConfig.textLight.withOpacity(0.7) : AppConfig.textDark.withOpacity(0.7),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: isDark ? AppConfig.textLight : AppConfig.textDark,
            ),
          ),
        ),
      ],
    );
  }

  void _openEditProfileSheet(UserModel user) {
    _statusController.text = user.currentStatus;
    _orgController.text = user.organization;
    _interestController.text = user.interestedField;
    _linkedinController.text = user.linkedinUrl ?? '';
    _githubController.text = user.githubUrl ?? '';

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: EdgeInsets.only(
              left: 24,
              right: 24,
              top: 24,
              bottom: 24 + MediaQuery.of(sheetContext).viewInsets.bottom,
            ),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xDE1A1D2B) : const Color(0xEEFFFFFF),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
              border: Border.all(
                color: isDark ? const Color(0x1BFFFFFF) : const Color(0x33FFFFFF),
                width: 1,
              ),
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.grey[700], borderRadius: BorderRadius.circular(2)),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Edit Profile & Social Links',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TactileInput(
                    labelText: 'Current Status',
                    hintText: 'e.g. Student, Software Engineer, Job Seeker',
                    controller: _statusController,
                  ),
                  const SizedBox(height: 16),
                  TactileInput(
                    labelText: 'Organization',
                    hintText: 'e.g. Stanford University, Google',
                    controller: _orgController,
                  ),
                  const SizedBox(height: 16),
                  TactileInput(
                    labelText: 'Dream Job / Interested Field',
                    hintText: 'e.g. Software Engineering, Data Science',
                    controller: _interestController,
                  ),
                  const SizedBox(height: 16),
                  TactileInput(
                    labelText: 'LinkedIn URL',
                    hintText: 'https://linkedin.com/in/username',
                    controller: _linkedinController,
                  ),
                  const SizedBox(height: 16),
                  TactileInput(
                    labelText: 'GitHub URL',
                    hintText: 'https://github.com/username',
                    controller: _githubController,
                  ),
                  const SizedBox(height: 28),
                  TactileButton(
                    text: 'Save Profile Details',
                    onPressed: () async {
                      final auth = Provider.of<AuthProvider>(context, listen: false);
                      final ok = await auth.editProfile({
                        'current_status': _statusController.text.trim(),
                        'organization': _orgController.text.trim(),
                        'interested_field': _interestController.text.trim(),
                        'linkedin_url': _linkedinController.text.trim(),
                        'github_url': _githubController.text.trim(),
                      });
                      if (mounted) {
                        Navigator.pop(sheetContext);
                        if (ok) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Profile updated successfully!'),
                              backgroundColor: Colors.green,
                            ),
                          );
                        } else {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(auth.errorMessage ?? 'Profile update failed.'),
                            ),
                          );
                        }
                      }
                    },
                    icon: Icons.check_circle_outline,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _showUploadDialog(List<int> bytes, String filename) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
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
              Navigator.pop(dialogContext);
              _certTitleController.clear();
            },
            child: Text('Cancel', style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted)),
          ),
          TextButton(
            onPressed: () async {
              final title = _certTitleController.text.trim();
              if (title.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter a certificate title.')),
                );
                return;
              }

              // Show uploading feedback
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Uploading certificate...')),
              );

              Navigator.pop(dialogContext); // Close dialog

              final auth = Provider.of<AuthProvider>(context, listen: false);
              final ok = await auth.uploadCertificate(title, bytes, filename);

              if (mounted) {
                if (ok) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Certificate uploaded successfully!'),
                      backgroundColor: Colors.green,
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(auth.errorMessage ?? 'Upload failed.'),
                      backgroundColor: Colors.redAccent,
                    ),
                  );
                }
              }
              _certTitleController.clear();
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

            final bool hasGoldFrame = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 2);
            final bool hasPlatinumFrame = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 7);
            final bool hasPurpleBadge = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 3);
            final bool hasCyberBadge = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 8);
            final bool hasFireAura = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 9);
            final bool hasIceAura = auth.inventory.any((item) => item['is_equipped'] == true && item['item_id'] == 10);
            final progress = (user.exp % 100) / 100.0;

            Widget avatarWidget = CircleAvatar(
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
            );

            // Apply Frame
            if (hasPlatinumFrame) {
              avatarWidget = RotatingPlatinumFrame(child: avatarWidget);
            } else if (hasGoldFrame) {
              avatarWidget = Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: AppConfig.goldGradient,
                ),
                child: avatarWidget,
              );
            }

            // Apply Aura
            if (hasFireAura) {
              avatarWidget = PulsatingAura(
                color1: Colors.deepOrange,
                color2: Colors.red,
                child: avatarWidget,
              );
            } else if (hasIceAura) {
              avatarWidget = PulsatingAura(
                color1: const Color(0xFF00E5FF),
                color2: const Color(0xFFE0F7FA),
                child: avatarWidget,
              );
            }

            BoxDecoration? badgeDecoration;
            if (hasPurpleBadge) {
              badgeDecoration = BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF8A2BE2).withOpacity(0.35),
                    blurRadius: 24,
                    spreadRadius: 3,
                  ),
                ],
              );
            } else if (hasCyberBadge) {
              badgeDecoration = BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF00E5FF).withOpacity(0.45),
                    blurRadius: 24,
                    spreadRadius: 3,
                  ),
                ],
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Avatar + Level card (Glass Card)
                Container(
                  decoration: badgeDecoration,
                  child: GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        avatarWidget,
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

                // Profile & Social Links Card
                Text(
                  'Profile & Social Links',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                TactileCard(
                  padding: const EdgeInsets.all(20),
                  radius: 30,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _buildProfileDetailRow(Icons.info_outline, 'Status', user.currentStatus.isNotEmpty ? user.currentStatus : 'Not set', isDark),
                                const SizedBox(height: 10),
                                _buildProfileDetailRow(Icons.business_rounded, 'Organization', user.organization.isNotEmpty ? user.organization : 'Not set', isDark),
                                const SizedBox(height: 10),
                                _buildProfileDetailRow(Icons.link, 'LinkedIn', user.linkedinUrl != null && user.linkedinUrl!.isNotEmpty ? user.linkedinUrl! : 'Not set', isDark),
                                const SizedBox(height: 10),
                                _buildProfileDetailRow(Icons.code_rounded, 'GitHub', user.githubUrl != null && user.githubUrl!.isNotEmpty ? user.githubUrl! : 'Not set', isDark),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: () => _openEditProfileSheet(user),
                            icon: const Icon(Icons.edit_outlined, color: AppConfig.primaryColor),
                          ),
                        ],
                      ),
                    ],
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
                  ...auth.certificates.map((cert) => GestureDetector(
                    onTap: () => _viewCertificate(cert),
                    child: TactileCard(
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
                    ),
                  )).toList(),
                
                const SizedBox(height: 100), // Safe spacing for floating bottom bar
              ],
            );
          },
        ),
      ),
    );
  }
}

class RotatingPlatinumFrame extends StatefulWidget {
  final Widget child;

  const RotatingPlatinumFrame({
    Key? key,
    required this.child,
  }) : super(key: key);

  @override
  State<RotatingPlatinumFrame> createState() => _RotatingPlatinumFrameState();
}

class _RotatingPlatinumFrameState extends State<RotatingPlatinumFrame> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RotationTransition(
      turns: _controller,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: const BoxDecoration(
          shape: BoxShape.circle,
          gradient: SweepGradient(
            colors: [
              Color(0xFFE5E5E5),
              Color(0xFFFFFFFF),
              Color(0xFFB0B0B0),
              Color(0xFFFFFFFF),
              Color(0xFFE5E5E5),
            ],
          ),
        ),
        child: RotationTransition(
          turns: ReverseAnimation(_controller), // Keep content upright
          child: widget.child,
        ),
      ),
    );
  }
}

class PulsatingAura extends StatefulWidget {
  final Color color1;
  final Color color2;
  final Widget child;

  const PulsatingAura({
    Key? key,
    required this.color1,
    required this.color2,
    required this.child,
  }) : super(key: key);

  @override
  State<PulsatingAura> createState() => _PulsatingAuraState();
}

class _PulsatingAuraState extends State<PulsatingAura> with SingleTickerProviderStateMixin {
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final val = _controller.value;
        return Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 84 + (val * 16),
              height: 84 + (val * 16),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    widget.color1.withOpacity(0.6 * (1.0 - val * 0.3)),
                    widget.color2.withOpacity(0.0),
                  ],
                ),
              ),
            ),
            widget.child,
          ],
        );
      },
    );
  }
}
