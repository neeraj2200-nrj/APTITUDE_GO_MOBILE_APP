import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../config.dart';
import '../../services/local_db.dart';
import '../../providers/auth_provider.dart';
import '../../providers/admin_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import '../candidate/pdf_viewer_screen.dart';
import '../candidate/image_viewer_screen.dart';

class AdminDashboard extends StatefulWidget {
  const AdminDashboard({Key? key}) : super(key: key);

  @override
  State<AdminDashboard> createState() => _AdminDashboardState();
}

class _AdminDashboardState extends State<AdminDashboard> {
  int _selectedTab = 0; // 0: Overview, 1: Users, 2: Questions, 3: Events, 4: Attempts
  bool _animateChart = false;
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = "";
  String _userRoleFilter = "All"; // "All", "Candidate", "Recruiter"
  String _questionCategoryFilter = "All"; // "All" or category slug
  String _questionDifficultyFilter = "All"; // "All", "EASY", "MEDIUM", "HARD"

  String _getRelativeTimeString(String? lastActiveStr) {
    if (lastActiveStr == null) return 'unknown';
    final parsed = DateTime.tryParse(lastActiveStr);
    if (parsed == null) return 'unknown';
    
    final difference = DateTime.now().difference(parsed);
    if (difference.inSeconds < 60) {
      return 'Just active';
    } else if (difference.inMinutes < 60) {
      final mins = difference.inMinutes;
      return '${mins}m ago';
    } else if (difference.inHours < 24) {
      final hrs = difference.inHours;
      return '${hrs}h ago';
    } else {
      final days = difference.inDays;
      return '${days}d ago';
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
          content: Text('Certificate file not found locally. If it was uploaded on another device or mode, the local file might be missing.'),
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

  Widget _buildDetailField(String label, String value, bool isDark) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: AppConfig.primaryColor,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value.isEmpty ? 'N/A' : value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isDark ? AppConfig.textLight : AppConfig.textDark,
            ),
          ),
        ],
      ),
    );
  }

  void _showUserDetailsSheet(Map<String, dynamic> user) {
    final admin = Provider.of<AdminProvider>(context, listen: false);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Filter attempts for this user
    final userAttempts = admin.allAttempts.where((a) => a['username'] == user['username']).toList();
    
    // Fetch certificates for this user
    final userItemsBox = LocalDatabase().userItemsBox;
    final userCerts = userItemsBox.values
        .where((item) => item['username'] == user['username'] && item['type'] == 'CERTIFICATE')
        .toList();
        
    final bool isCompany = user['is_company'] == true;
    final String roleLabel = isCompany ? 'Recruiter' : 'Candidate';
    
    // Calculate attempts stats if candidate
    int totalScore = 0;
    for (var att in userAttempts) {
      totalScore += int.tryParse(att['score'].toString()) ?? 0;
    }
    final double avgScore = userAttempts.isNotEmpty ? totalScore / userAttempts.length : 0.0;

    // Check Inactivity Purpose flag
    bool isInactivePurpose = false;
    final attemptsCount = userAttempts.length;
    final isCandidate = (user['is_company'] ?? false) == false && (user['is_superuser'] ?? false) == false;
    if (isCandidate && user['last_active_at'] != null) {
      final lastActive = DateTime.tryParse(user['last_active_at'].toString());
      if (lastActive != null) {
        final diff = DateTime.now().difference(lastActive);
        if (diff.inHours >= 24) {
          isInactivePurpose = attemptsCount == 0;
        }
      }
    }
    final String relativeActive = _getRelativeTimeString(user['last_active_at']);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withOpacity(0.55),
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.85,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF131524) : const Color(0xFFF4F6FA),
            borderRadius: const BorderRadius.only(
              topLeft: Radius.circular(30),
              topRight: Radius.circular(30),
            ),
            border: Border.all(
              color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
              width: 1.5,
            ),
          ),
          child: Column(
            children: [
              // Pull Bar indicator
              const SizedBox(height: 12),
              Container(
                width: 48,
                height: 5,
                decoration: BoxDecoration(
                  color: isDark ? Colors.white24 : Colors.black26,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              const SizedBox(height: 16),
              
              // Header Row (Avatar + Basic Info + Close button)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 30,
                      backgroundColor: isCompany ? AppConfig.secondaryColor : AppConfig.primaryColor,
                      child: Text(
                        (user['username'] ?? 'U')[0].toUpperCase(),
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white, 
                          fontWeight: FontWeight.bold,
                          fontSize: 24,
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  user['username'] ?? '',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: (isCompany ? AppConfig.secondaryColor : AppConfig.primaryColor).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Text(
                                  roleLabel,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 9,
                                    fontWeight: FontWeight.bold,
                                    color: isCompany ? AppConfig.secondaryColor : AppConfig.primaryColor,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            user['email'] ?? '',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 13,
                              color: AppConfig.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              
              // Scrollable Details Body
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Inactivity Diagnostic Card
                      TactileCard(
                        radius: 20,
                        padding: const EdgeInsets.all(14),
                        color: isInactivePurpose 
                            ? (isDark ? const Color(0xFF3E1F1A) : const Color(0xFFFFEBEE))
                            : null,
                        child: Row(
                          children: [
                            Icon(
                              isInactivePurpose ? Icons.warning_amber_rounded : Icons.info_outline_rounded,
                              color: isInactivePurpose ? AppConfig.dangerColor : AppConfig.primaryColor,
                              size: 24,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isInactivePurpose ? 'Flagged: Inactive Purpose Account' : 'Account Activity Metrics',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 13,
                                      color: isInactivePurpose ? AppConfig.dangerColor : (isDark ? AppConfig.textLight : AppConfig.textDark),
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    isInactivePurpose
                                        ? 'This user created the account but has remained inactive with 0 test attempts for more than 24 hours.'
                                        : 'Active on: ${user['last_active_at'] != null ? user['last_active_at'].toString().replaceAll('T', ' ').substring(0, 16) : 'N/A'} ($relativeActive)',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: isInactivePurpose
                                          ? (isDark ? AppConfig.textLight.withOpacity(0.8) : Colors.red[900])
                                          : AppConfig.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      
                      // Candidate or Recruiter details
                      Text(
                        'Profile Information',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TactileCard(
                        radius: 20,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: isCompany 
                              ? [
                                  _buildDetailField('Organization', user['organization'] ?? 'N/A', isDark),
                                  const Divider(color: Colors.white12, height: 16),
                                  _buildDetailField('Hiring Focus', user['hiring_focus'] ?? 'N/A', isDark),
                                  if (user['linkedin_url'] != null && user['linkedin_url'].toString().isNotEmpty) ...[
                                    const Divider(color: Colors.white12, height: 16),
                                    _buildDetailField('LinkedIn', user['linkedin_url'].toString(), isDark),
                                  ]
                                ]
                              : [
                                  Row(
                                    children: [
                                      Expanded(child: _buildDetailField('Level', '${user['level'] ?? 1}', isDark)),
                                      Expanded(child: _buildDetailField('EXP', '${user['exp'] ?? 0}', isDark)),
                                    ],
                                  ),
                                  const Divider(color: Colors.white12, height: 16),
                                  Row(
                                    children: [
                                      Expanded(child: _buildDetailField('Coins', '${user['coins'] ?? 0}', isDark)),
                                      Expanded(child: _buildDetailField('Lives', '${user['lives'] ?? 5}', isDark)),
                                    ],
                                  ),
                                  const Divider(color: Colors.white12, height: 16),
                                  _buildDetailField('Current Status', user['current_status'] ?? 'N/A', isDark),
                                  const Divider(color: Colors.white12, height: 16),
                                  _buildDetailField('Interested Field', user['interested_field'] ?? 'N/A', isDark),
                                  if (user['organization'] != null && user['organization'].toString().isNotEmpty) ...[
                                    const Divider(color: Colors.white12, height: 16),
                                    _buildDetailField('School/Org', user['organization'].toString(), isDark),
                                  ],
                                  if (user['linkedin_url'] != null && user['linkedin_url'].toString().isNotEmpty) ...[
                                    const Divider(color: Colors.white12, height: 16),
                                    _buildDetailField('LinkedIn', user['linkedin_url'].toString(), isDark),
                                  ],
                                  if (user['github_url'] != null && user['github_url'].toString().isNotEmpty) ...[
                                    const Divider(color: Colors.white12, height: 16),
                                    _buildDetailField('GitHub', user['github_url'].toString(), isDark),
                                  ],
                                ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      // Test history section (if candidate)
                      if (!isCompany) ...[
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Test Attempts (${userAttempts.length})',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            if (userAttempts.isNotEmpty)
                              Text(
                                'Avg Score: ${avgScore.toStringAsFixed(1)}',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: AppConfig.primaryColor,
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        if (userAttempts.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            alignment: Alignment.center,
                            child: Text(
                              'No test attempts logged.',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: userAttempts.length,
                            itemBuilder: (context, idx) {
                              final att = userAttempts[idx];
                              final score = int.tryParse(att['score'].toString()) ?? 0;
                              final total = int.tryParse(att['total_questions'].toString()) ?? 10;
                              final dateStr = att['completed_at'] ?? '';
                              final formattedDate = dateStr.length >= 10 ? dateStr.substring(0, 10) : dateStr;

                              return Card(
                                color: isDark ? const Color(0xFF1F2236) : Colors.white,
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  dense: true,
                                  title: Text(
                                    att['category_name'] ?? 'General Aptitude',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                    ),
                                  ),
                                  subtitle: Text(
                                    'Completed on $formattedDate',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: AppConfig.textMuted,
                                      fontSize: 10,
                                    ),
                                  ),
                                  trailing: Text(
                                    'Score: $score/$total',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.w800,
                                      color: score >= 6 ? AppConfig.successColor : AppConfig.dangerColor,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        const SizedBox(height: 20),
                        
                        // Certificates section
                        Text(
                          'Certificates (${userCerts.length})',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (userCerts.isEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(vertical: 24),
                            alignment: Alignment.center,
                            child: Text(
                              'No certificates uploaded.',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.textMuted,
                                fontSize: 13,
                              ),
                            ),
                          )
                        else
                          ListView.builder(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: userCerts.length,
                            itemBuilder: (context, idx) {
                              final cert = userCerts[idx];
                              return Card(
                                color: isDark ? const Color(0xFF1F2236) : Colors.white,
                                margin: const EdgeInsets.only(bottom: 8),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                                child: ListTile(
                                  dense: true,
                                  leading: const Icon(Icons.workspace_premium_rounded, color: Colors.amber, size: 24),
                                  title: Text(
                                    cert['title'] ?? 'Certificate',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.bold,
                                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                    ),
                                  ),
                                  subtitle: Text(
                                    cert['uploaded_at'] != null 
                                        ? 'Uploaded: ${cert['uploaded_at'].toString().substring(0, 10)}'
                                        : 'Uploaded: N/A',
                                    style: GoogleFonts.plusJakartaSans(
                                      color: AppConfig.textMuted,
                                      fontSize: 10,
                                    ),
                                  ),
                                  trailing: IconButton(
                                    icon: const Icon(Icons.visibility_outlined, color: AppConfig.primaryColor, size: 20),
                                    onPressed: () => _viewCertificate(cert),
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void initState() {
    super.initState();
    _searchController.addListener(() {
      setState(() {
        _searchQuery = _searchController.text.trim().toLowerCase();
      });
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<AdminProvider>(context, listen: false).fetchAdminDashboard();
      Future.delayed(const Duration(milliseconds: 200), () {
        if (mounted) {
          setState(() {
            _animateChart = true;
          });
        }
      });
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _confirmDeleteUser(int id, String username) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Confirm Deletion', 
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        content: Text(
          'Are you sure you want to permanently delete user "$username"? All associated profile logs, tests, and progress data will be deleted.',
          style: GoogleFonts.plusJakartaSans(color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text(
              'Cancel', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final admin = Provider.of<AdminProvider>(context, listen: false);
              final ok = await admin.deleteUser(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: ok ? AppConfig.successColor : AppConfig.dangerColor,
                    content: Text(
                      ok ? 'User deleted successfully.' : (admin.errorMessage ?? 'Deletion failed.'),
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }
            },
            child: Text(
              'Delete', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.dangerColor),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmDeleteQuestion(int id, String text) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Delete Question', 
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        content: Text(
          'Delete question: "${text.length > 60 ? text.substring(0, 57) + '...' : text}"?\nThis cannot be undone.',
          style: GoogleFonts.plusJakartaSans(color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text(
              'Cancel', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final admin = Provider.of<AdminProvider>(context, listen: false);
              final ok = await admin.deleteQuestion(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: ok ? AppConfig.successColor : AppConfig.dangerColor,
                    content: Text(
                      ok ? 'Question deleted successfully.' : (admin.errorMessage ?? 'Failed to delete question.'),
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }
            },
            child: Text(
              'Delete', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.dangerColor),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmCancelEvent(int id, String title) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Cancel Timed Challenge', 
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        content: Text(
          'Are you sure you want to cancel the recruiter assessment "$title"? This removes the event globally from all candidate feeds.',
          style: GoogleFonts.plusJakartaSans(color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text(
              'Cancel', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final admin = Provider.of<AdminProvider>(context, listen: false);
              final ok = await admin.deleteEvent(id);
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: ok ? AppConfig.successColor : AppConfig.dangerColor,
                    content: Text(
                      ok ? 'Recruiter event cancelled.' : (admin.errorMessage ?? 'Failed to cancel event.'),
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }
            },
            child: Text(
              'Confirm Cancel', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.dangerColor),
            ),
          ),
        ],
      ),
    );
  }

  void _confirmClearAttempts() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Text(
          'Clear History Logs', 
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        content: Text(
          'Are you sure you want to clear ALL candidate test attempts history? This wipes cumulative scores from analytics.',
          style: GoogleFonts.plusJakartaSans(color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context), 
            child: Text(
              'Cancel', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final admin = Provider.of<AdminProvider>(context, listen: false);
              final ok = await admin.clearAttempts();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    backgroundColor: ok ? AppConfig.successColor : AppConfig.dangerColor,
                    content: Text(
                      ok ? 'Practice histories cleared.' : (admin.errorMessage ?? 'Failed to clear attempts.'),
                      style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  ),
                );
              }
            },
            child: Text(
              'Wipe Logs', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.dangerColor),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuestionDialog({Map<String, dynamic>? existingQuestion}) {
    final admin = Provider.of<AdminProvider>(context, listen: false);
    final categories = admin.categories;

    String selectedSlug = categories.isNotEmpty ? categories[0]['slug'] : 'general-aptitude';
    String selectedDifficulty = 'MEDIUM';
    String correctOption = 'A';

    final qTextController = TextEditingController();
    final optAController = TextEditingController();
    final optBController = TextEditingController();
    final optCController = TextEditingController();
    final optDController = TextEditingController();
    final explanationController = TextEditingController();

    if (existingQuestion != null) {
      selectedSlug = existingQuestion['category_slug'] ?? selectedSlug;
      selectedDifficulty = existingQuestion['difficulty'] ?? 'MEDIUM';
      
      qTextController.text = existingQuestion['text'] ?? '';
      explanationController.text = existingQuestion['explanation'] ?? '';

      final List<dynamic> options = existingQuestion['options'] ?? [];
      String optA = '';
      String optB = '';
      String optC = '';
      String optD = '';
      for (var opt in options) {
        final idStr = opt['id']?.toString();
        final text = opt['text']?.toString() ?? '';
        final isCorrect = opt['is_correct'] == true;
        if (idStr == '1') {
          optA = text;
          if (isCorrect) correctOption = 'A';
        } else if (idStr == '2') {
          optB = text;
          if (isCorrect) correctOption = 'B';
        } else if (idStr == '3') {
          optC = text;
          if (isCorrect) correctOption = 'C';
        } else if (idStr == '4') {
          optD = text;
          if (isCorrect) correctOption = 'D';
        }
      }

      if (optA.isEmpty && options.isNotEmpty) {
        optA = options[0]['text']?.toString() ?? '';
        if (options[0]['is_correct'] == true) correctOption = 'A';
      }
      if (optB.isEmpty && options.length > 1) {
        optB = options[1]['text']?.toString() ?? '';
        if (options[1]['is_correct'] == true) correctOption = 'B';
      }
      if (optC.isEmpty && options.length > 2) {
        optC = options[2]['text']?.toString() ?? '';
        if (options[2]['is_correct'] == true) correctOption = 'C';
      }
      if (optD.isEmpty && options.length > 3) {
        optD = options[3]['text']?.toString() ?? '';
        if (options[3]['is_correct'] == true) correctOption = 'D';
      }

      optAController.text = optA;
      optBController.text = optB;
      optCController.text = optC;
      optDController.text = optD;
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;

    showGeneralDialog(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'QuestionDialog',
      barrierColor: Colors.black.withOpacity(0.4),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (context, anim1, anim2) {
        return StatefulBuilder(
          builder: (context, setStateBuilder) {
            return Center(
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
                child: SingleChildScrollView(
                  child: Dialog(
                    backgroundColor: Colors.transparent,
                    elevation: 0,
                    insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                    child: Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(maxWidth: 450),
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xE61B1E30) : const Color(0xE6FFFFFF),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                          width: 1.5,
                        ),
                        boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Center(
                            child: Text(
                              existingQuestion == null ? 'Add New MCQ Question' : 'Edit MCQ Question',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 18,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(height: 16),
                          
                          // Dropdown for Category
                          DropdownButtonFormField<String>(
                            value: selectedSlug,
                            dropdownColor: isDark ? const Color(0xFF1B1E30) : Colors.white,
                            style: GoogleFonts.plusJakartaSans(
                              color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              fontSize: 14,
                            ),
                            decoration: InputDecoration(
                              labelText: 'Topic Category',
                              labelStyle: GoogleFonts.plusJakartaSans(color: AppConfig.primaryColor, fontWeight: FontWeight.bold),
                              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            ),
                            items: categories.map((cat) {
                              return DropdownMenuItem<String>(
                                value: cat['slug'],
                                child: Text(cat['name'] ?? ''),
                              );
                            }).toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setStateBuilder(() => selectedSlug = val);
                              }
                            },
                          ),
                          const SizedBox(height: 12),

                          // Difficulty / Correct option Selector row
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: selectedDifficulty,
                                  dropdownColor: isDark ? const Color(0xFF1B1E30) : Colors.white,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                    fontSize: 14,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Difficulty',
                                    labelStyle: GoogleFonts.plusJakartaSans(color: AppConfig.primaryColor, fontWeight: FontWeight.bold),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 'EASY', child: Text('Easy')),
                                    DropdownMenuItem(value: 'MEDIUM', child: Text('Medium')),
                                    DropdownMenuItem(value: 'HARD', child: Text('Hard')),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      setStateBuilder(() => selectedDifficulty = val);
                                    }
                                  },
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  value: correctOption,
                                  dropdownColor: isDark ? const Color(0xFF1B1E30) : Colors.white,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                    fontSize: 14,
                                  ),
                                  decoration: InputDecoration(
                                    labelText: 'Correct Option',
                                    labelStyle: GoogleFonts.plusJakartaSans(color: AppConfig.primaryColor, fontWeight: FontWeight.bold),
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  ),
                                  items: const [
                                    DropdownMenuItem(value: 'A', child: Text('Option A')),
                                    DropdownMenuItem(value: 'B', child: Text('Option B')),
                                    DropdownMenuItem(value: 'C', child: Text('Option C')),
                                    DropdownMenuItem(value: 'D', child: Text('Option D')),
                                  ],
                                  onChanged: (val) {
                                    if (val != null) {
                                      setStateBuilder(() => correctOption = val);
                                    }
                                  },
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Question Text
                          TactileInput(
                            labelText: 'Question Text',
                            hintText: 'Enter question formulation',
                            controller: qTextController,
                          ),
                          const SizedBox(height: 12),

                          // Options A & B Row
                          Row(
                            children: [
                              Expanded(
                                child: TactileInput(
                                  labelText: 'Option A',
                                  hintText: 'First choice',
                                  controller: optAController,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TactileInput(
                                  labelText: 'Option B',
                                  hintText: 'Second choice',
                                  controller: optBController,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Options C & D Row
                          Row(
                            children: [
                              Expanded(
                                child: TactileInput(
                                  labelText: 'Option C',
                                  hintText: 'Third choice',
                                  controller: optCController,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: TactileInput(
                                  labelText: 'Option D',
                                  hintText: 'Fourth choice',
                                  controller: optDController,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),

                          // Explanation
                          TactileInput(
                            labelText: 'Explanation (Optional)',
                            hintText: 'Brief solution explanation',
                            controller: explanationController,
                          ),
                          const SizedBox(height: 20),

                          Row(
                            children: [
                              Expanded(
                                child: TextButton(
                                  onPressed: () => Navigator.of(context).pop(),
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
                                  text: existingQuestion == null ? 'Submit' : 'Save',
                                  onPressed: () async {
                                    final text = qTextController.text.trim();
                                    final optA = optAController.text.trim();
                                    final optB = optBController.text.trim();
                                    final optC = optCController.text.trim();
                                    final optD = optDController.text.trim();
                                    final explanation = explanationController.text.trim();

                                    if (text.isEmpty || optA.isEmpty || optB.isEmpty || optC.isEmpty || optD.isEmpty) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        const SnackBar(
                                          backgroundColor: AppConfig.dangerColor,
                                          content: Text('Please fill all questions and choices.'),
                                        ),
                                      );
                                      return;
                                    }

                                    final options = [
                                      {'id': 1, 'text': optA, 'is_correct': correctOption == 'A'},
                                      {'id': 2, 'text': optB, 'is_correct': correctOption == 'B'},
                                      {'id': 3, 'text': optC, 'is_correct': correctOption == 'C'},
                                      {'id': 4, 'text': optD, 'is_correct': correctOption == 'D'},
                                    ];

                                    Navigator.of(context).pop();
                                    
                                    final bool success;
                                    if (existingQuestion != null) {
                                      success = await admin.updateQuestion(
                                        id: existingQuestion['id'],
                                        text: text,
                                        categorySlug: selectedSlug,
                                        difficulty: selectedDifficulty,
                                        options: options,
                                        explanation: explanation,
                                      );
                                    } else {
                                      success = await admin.addQuestion(
                                        text: text,
                                        categorySlug: selectedSlug,
                                        difficulty: selectedDifficulty,
                                        options: options,
                                        explanation: explanation,
                                      );
                                    }

                                    if (mounted) {
                                      ScaffoldMessenger.of(context).showSnackBar(
                                        SnackBar(
                                          backgroundColor: success ? AppConfig.successColor : AppConfig.dangerColor,
                                          content: Text(
                                            success
                                                ? (existingQuestion == null ? 'Question added successfully!' : 'Question updated successfully!')
                                                : (existingQuestion == null ? 'Failed to add question.' : 'Failed to update question.'),
                                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold),
                                          ),
                                        ),
                                      );
                                    }
                                  },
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
            );
          },
        );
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return EtherealBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(
          title: Text(
            'System Admin', 
            style: GoogleFonts.plusJakartaSans(
              fontWeight: FontWeight.w800, 
              color: AppConfig.primaryColor,
              letterSpacing: -0.5,
            ),
          ),
          actions: [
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
            Column(
              children: [
                Expanded(
                  child: Consumer<AdminProvider>(
                    builder: (context, admin, child) {
                      if (admin.isLoading && admin.stats.isEmpty) {
                        return const Center(child: CircularProgressIndicator(color: AppConfig.primaryColor));
                      }
                      return _buildActiveTabContent(admin, isDark);
                    },
                  ),
                ),
              ],
            ),
            
            // Premium Neumorphic Floating Navigation Bar Capsule (Translucent Backdrop)
            Positioned(
              left: 20,
              right: 20,
              bottom: 16,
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
                              key: const ValueKey('overview'),
                              isSelected: _selectedTab == 0,
                              outlineIcon: Icons.dashboard_outlined,
                              filledIcon: Icons.dashboard,
                              label: 'Overview',
                              onTap: () {
                                setState(() {
                                  _selectedTab = 0;
                                  _searchController.clear();
                                  _searchQuery = "";
                                });
                              },
                            ),
                          ),
                          Expanded(
                            child: AnimatedNavItem(
                              key: const ValueKey('users'),
                              isSelected: _selectedTab == 1,
                              outlineIcon: Icons.people_outline,
                              filledIcon: Icons.people,
                              label: 'Users',
                              onTap: () {
                                setState(() {
                                  _selectedTab = 1;
                                  _searchController.clear();
                                  _searchQuery = "";
                                });
                              },
                            ),
                          ),
                          Expanded(
                            child: AnimatedNavItem(
                              key: const ValueKey('questions'),
                              isSelected: _selectedTab == 2,
                              outlineIcon: Icons.question_answer_outlined,
                              filledIcon: Icons.question_answer,
                              label: 'Questions',
                              onTap: () {
                                setState(() {
                                  _selectedTab = 2;
                                  _searchController.clear();
                                  _searchQuery = "";
                                });
                              },
                            ),
                          ),
                          Expanded(
                            child: AnimatedNavItem(
                              key: const ValueKey('events'),
                              isSelected: _selectedTab == 3,
                              outlineIcon: Icons.event_available_outlined,
                              filledIcon: Icons.event_available,
                              label: 'Events',
                              onTap: () {
                                setState(() {
                                  _selectedTab = 3;
                                  _searchController.clear();
                                  _searchQuery = "";
                                });
                              },
                            ),
                          ),
                          Expanded(
                            child: AnimatedNavItem(
                              key: const ValueKey('attempts'),
                              isSelected: _selectedTab == 4,
                              outlineIcon: Icons.history_outlined,
                              filledIcon: Icons.history,
                              label: 'Attempts',
                              onTap: () {
                                setState(() {
                                  _selectedTab = 4;
                                  _searchController.clear();
                                  _searchQuery = "";
                                });
                              },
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
      ),
    );
  }

  Widget _buildActiveTabContent(AdminProvider admin, bool isDark) {
    switch (_selectedTab) {
      case 0:
        return _buildOverviewTab(admin, isDark);
      case 1:
        return _buildUsersTab(admin, isDark);
      case 2:
        return _buildQuestionsTab(admin, isDark);
      case 3:
        return _buildEventsTab(admin, isDark);
      case 4:
        return _buildAttemptsTab(admin, isDark);
      default:
        return const SizedBox.shrink();
    }
  }

  // ── TAB 0: OVERVIEW ──
  Widget _buildOverviewTab(AdminProvider admin, bool isDark) {
    final stats = admin.stats;
    return RefreshIndicator(
      color: AppConfig.primaryColor,
      onRefresh: () => admin.fetchAdminDashboard(),
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 8.0, bottom: 96.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 1.4,
              children: [
                _buildMetricCard('Total Users', '${stats['total_users'] ?? 0}', Icons.people_rounded, AppConfig.primaryColor, isDark),
                _buildMetricCard('Questions', '${stats['total_questions'] ?? 0}', Icons.question_answer_rounded, AppConfig.secondaryColor, isDark),
                _buildMetricCard('Tests Taken', '${stats['total_tests_taken'] ?? 0}', Icons.assignment_turned_in_rounded, const Color(0xFFE65100), isDark),
                _buildMetricCard('Items Sold', '${stats['total_items_sold'] ?? 0}', Icons.shopping_bag_rounded, AppConfig.tertiaryColor, isDark),
              ],
            ),
            const SizedBox(height: 24),
            
            // Malpractice Control Toggle & Detailed Settings Group
            GlassCard(
              radius: 24,
              padding: const EdgeInsets.all(18),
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
                            Text(
                              'Global Anti-Malpractice',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.w800, 
                                fontSize: 15,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Enable active proctoring, app switch, split-screen, and native security controls.',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.textMuted, 
                                fontSize: 11,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Switch(
                        value: admin.antiMalpracticeEnabled,
                        activeColor: AppConfig.primaryColor,
                        activeTrackColor: AppConfig.primaryLightColor.withOpacity(0.5),
                        onChanged: (val) {
                          admin.toggleMalpractice();
                        },
                      ),
                    ],
                  ),
                  if (admin.antiMalpracticeEnabled) ...[
                    const Divider(height: 24, color: Colors.white24),
                    Text(
                      'Solo Practice Protection Settings',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppConfig.primaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildSubToggleRow('App Switch Detection (-15 pts)', admin.soloAppSwitchEnabled, (val) {
                      admin.updateSetting('solo_app_switch_enabled', val);
                    }, isDark),
                    _buildSubToggleRow('Split Screen Detection (-25 pts)', admin.soloSplitScreenEnabled, (val) {
                      admin.updateSetting('solo_split_screen_enabled', val);
                    }, isDark),
                    _buildSubToggleRow('Screenshot Prevention (FLAG_SECURE) (-10 pts)', admin.soloScreenshotEnabled, (val) {
                      admin.updateSetting('solo_screenshot_enabled', val);
                    }, isDark),
                    _buildSubToggleRow('Screen Recording Detection (-30 pts)', admin.soloScreenRecordingEnabled, (val) {
                      admin.updateSetting('solo_screen_recording_enabled', val);
                    }, isDark),
                    const Divider(height: 24, color: Colors.white24),
                    Text(
                      'Recruiter Event Protection Settings',
                      style: GoogleFonts.plusJakartaSans(
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                        color: AppConfig.secondaryColor,
                      ),
                    ),
                    const SizedBox(height: 8),
                    _buildSubToggleRow('App Switch Detection (-15 pts)', admin.recruiterAppSwitchEnabled, (val) {
                      admin.updateSetting('recruiter_app_switch_enabled', val);
                    }, isDark),
                    _buildSubToggleRow('Split Screen Detection (-25 pts)', admin.recruiterSplitScreenEnabled, (val) {
                      admin.updateSetting('recruiter_split_screen_enabled', val);
                    }, isDark),
                    _buildSubToggleRow('Screenshot Prevention (FLAG_SECURE) (-10 pts)', admin.recruiterScreenshotEnabled, (val) {
                      admin.updateSetting('recruiter_screenshot_enabled', val);
                    }, isDark),
                    _buildSubToggleRow('Screen Recording Detection (-30 pts)', admin.recruiterScreenRecordingEnabled, (val) {
                      admin.updateSetting('recruiter_screen_recording_enabled', val);
                    }, isDark),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Visual Analytics Line Chart
            Text(
              'User Acquisition Growth',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16, 
                fontWeight: FontWeight.w800,
                color: isDark ? AppConfig.textLight : AppConfig.textDark,
              ),
            ),
            const SizedBox(height: 12),
            if (admin.growthData.isNotEmpty)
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
                            if (idx >= 0 && idx < admin.growthLabels.length) {
                              return Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: Text(
                                  admin.growthLabels[idx],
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
                          admin.growthData.length,
                          (i) => FlSpot(i.toDouble(), _animateChart ? admin.growthData[i].toDouble() : 0.0),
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
                  ),
                  duration: const Duration(milliseconds: 1000),
                  curve: Curves.easeOutCubic,
                ),
              ),
            const SizedBox(height: 24),
            
            // Popular Store Items Catalog
            Text(
              'Popular Store Items',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16, 
                fontWeight: FontWeight.w800,
                color: isDark ? AppConfig.textLight : AppConfig.textDark,
              ),
            ),
            const SizedBox(height: 12),
            GlassCard(
              radius: 24,
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: admin.popularItems.isEmpty
                    ? [
                        Padding(
                          padding: const EdgeInsets.all(24.0), 
                          child: Text(
                            'No sales records.', 
                            style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                          ),
                        )
                      ]
                    : admin.popularItems.map<Widget>((item) => ListTile(
                        leading: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: AppConfig.primaryColor.withOpacity(0.1),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: Icon(
                            item['id'] == 1 
                                ? Icons.favorite_rounded 
                                : item['id'] == 2 
                                    ? Icons.portrait_rounded 
                                    : Icons.workspace_premium_rounded, 
                            color: AppConfig.primaryColor, 
                            size: 20,
                          ),
                        ),
                        title: Text(
                          item['name'] ?? '',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                        ),
                        subtitle: Text(
                          'Sold count: ${item['sold_count'] ?? 0}',
                          style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 12),
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.monetization_on_rounded, color: Colors.amber, size: 16),
                            const SizedBox(width: 4),
                            Text(
                              '${item['cost']}', 
                              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.w800, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                            ),
                          ],
                        ),
                      )).toList(),
              ),
            ),
            const SizedBox(height: 24),
            
            // Recent Registrations
            Text(
              'Recent Registrations',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 16, 
                fontWeight: FontWeight.w800,
                color: isDark ? AppConfig.textLight : AppConfig.textDark,
              ),
            ),
            const SizedBox(height: 12),
            admin.recentUsers.isEmpty
                ? GlassCard(
                    padding: const EdgeInsets.all(24),
                    child: Center(
                      child: Text(
                        'No custom users registered.',
                        style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                      ),
                    ),
                  )
                : ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: admin.recentUsers.length,
                    itemBuilder: (context, index) {
                      final u = admin.recentUsers[index];
                      return GlassCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(4),
                        radius: 30,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: u['is_company'] == true ? AppConfig.secondaryColor : AppConfig.primaryColor,
                            child: Text(
                              (u['username'] ?? 'U')[0].toUpperCase(),
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                            ),
                          ),
                          title: Text(
                            u['username'] ?? '', 
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppConfig.textLight : AppConfig.textDark,
                            ),
                          ),
                          subtitle: Text(
                            u['is_company'] == true ? 'Recruiter' : 'Candidate',
                            style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 11, fontWeight: FontWeight.bold),
                          ),
                          trailing: IconButton(
                            onPressed: () => _confirmDeleteUser(u['id'], u['username']),
                            icon: const Icon(Icons.delete_outline_rounded, color: AppConfig.dangerColor),
                          ),
                        ),
                      );
                    },
                  ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _buildMetricCard(String title, String value, IconData icon, Color color, bool isDark) {
    return TactileCard(
      radius: 30,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: color.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: color, size: 20),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            title,
            style: GoogleFonts.plusJakartaSans(
              color: AppConfig.textMuted,
              fontSize: 12,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoleFilterPill(String label, bool isDark) {
    final isSelected = _userRoleFilter == label;
    return GestureDetector(
      onTap: () {
        setState(() {
          _userRoleFilter = label;
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected
              ? AppConfig.primaryColor
              : (isDark ? const Color(0xFF1B1E30) : const Color(0xFFF0F2F8)),
          borderRadius: BorderRadius.circular(20),
          boxShadow: AppConfig.neumorphicRaisedShadows(isDark: isDark),
        ),
        child: Text(
          label == "All" ? "All Users" : (label == "Candidate" ? "Candidates" : "Recruiters"),
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isSelected
                ? Colors.white
                : (isDark ? AppConfig.textLight : AppConfig.textDark),
          ),
        ),
      ),
    );
  }

  // ── TAB 1: USER MANAGEMENT ──
  Widget _buildUsersTab(AdminProvider admin, bool isDark) {
    final filtered = admin.allUsers.where((u) {
      final String uName = (u['username'] ?? '').toString().toLowerCase();
      final String uEmail = (u['email'] ?? '').toString().toLowerCase();
      final matchesSearch = uName.contains(_searchQuery) || uEmail.contains(_searchQuery);
      if (!matchesSearch) return false;

      final isCompany = u['is_company'] == true;
      if (_userRoleFilter == "Candidate" && isCompany) return false;
      if (_userRoleFilter == "Recruiter" && !isCompany) return false;
      return true;
    }).toList();

    return Stack(
      children: [
        // Full screen height list view
        RefreshIndicator(
          color: AppConfig.primaryColor,
          edgeOffset: 140.0,
          onRefresh: () => admin.fetchAdminDashboard(),
          child: filtered.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 148.0, bottom: 96.0),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.group_off_rounded, color: AppConfig.textMuted, size: 48),
                            const SizedBox(height: 12),
                            Text(
                              'No registered users found.',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 148.0, bottom: 96.0),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final u = filtered[index];
                    final isCompany = u['is_company'] == true;
                    
                    final attemptsCount = admin.allAttempts.where((a) => a['username'] == u['username']).length;
                    bool isInactivePurpose = false;
                    final isCandidate = u['is_company'] != true && u['is_superuser'] != true;
                    if (isCandidate && u['last_active_at'] != null) {
                      final lastActive = DateTime.tryParse(u['last_active_at'].toString());
                      if (lastActive != null) {
                        final diff = DateTime.now().difference(lastActive);
                        if (diff.inHours >= 24) {
                          isInactivePurpose = attemptsCount == 0;
                        }
                      }
                    }
                    final String relativeActive = _getRelativeTimeString(u['last_active_at']);
                    
                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(6),
                      radius: 24,
                      child: ListTile(
                        onTap: () => _showUserDetailsSheet(u),
                        leading: CircleAvatar(
                          backgroundColor: isCompany ? AppConfig.secondaryColor : AppConfig.primaryColor,
                          child: Text(
                            (u['username'] ?? 'U')[0].toUpperCase(),
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ),
                        title: Row(
                          children: [
                            Flexible(
                              child: Text(
                                u['username'] ?? '',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                              decoration: BoxDecoration(
                                color: (isCompany ? AppConfig.secondaryColor : AppConfig.primaryColor).withOpacity(0.1),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                isCompany ? 'Recruiter' : 'Candidate',
                                style: GoogleFonts.plusJakartaSans(
                                  fontSize: 9,
                                  fontWeight: FontWeight.bold,
                                  color: isCompany ? AppConfig.secondaryColor : AppConfig.primaryColor,
                                ),
                              ),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 2),
                            Text(
                              u['email'] ?? '',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 11),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            Text(
                              isCompany 
                                  ? 'Focus: ${u['hiring_focus']?.isNotEmpty == true ? u['hiring_focus'] : 'N/A'}'
                                  : 'Level: ${u['level'] ?? 1} | Coins: ${u['coins'] ?? 0}',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 10, fontWeight: FontWeight.w600),
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 4),
                            Row(
                              children: [
                                Icon(
                                  Icons.access_time_rounded, 
                                  size: 11, 
                                  color: isDark ? AppConfig.textLight.withOpacity(0.5) : AppConfig.textMuted,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'Active: $relativeActive',
                                  style: GoogleFonts.plusJakartaSans(
                                    fontSize: 10,
                                    color: isDark ? AppConfig.textLight.withOpacity(0.6) : AppConfig.textMuted,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),
                            if (isInactivePurpose) ...[
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: AppConfig.dangerColor.withOpacity(0.12),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.warning_amber_rounded, 
                                      color: AppConfig.dangerColor, 
                                      size: 11,
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Inactive Purpose Account',
                                      style: GoogleFonts.plusJakartaSans(
                                        color: AppConfig.dangerColor,
                                        fontSize: 9,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                        trailing: IconButton(
                          onPressed: () => _confirmDeleteUser(u['id'], u['username']),
                          icon: const Icon(Icons.delete_outline_rounded, color: AppConfig.dangerColor),
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Floating Translucent Header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xCC111422) : const Color(0xCCF0F2F8),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                      width: 1.5,
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TactileInput(
                      labelText: 'Search Users',
                      hintText: 'Search by username or email...',
                      prefixIcon: Icons.search_rounded,
                      controller: _searchController,
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _buildRoleFilterPill("All", isDark),
                        const SizedBox(width: 10),
                        _buildRoleFilterPill("Candidate", isDark),
                        const SizedBox(width: 10),
                        _buildRoleFilterPill("Recruiter", isDark),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── TAB 2: QUESTION MANAGEMENT ──
  Widget _buildQuestionsTab(AdminProvider admin, bool isDark) {
    final filtered = admin.allQuestions.where((q) {
      final String text = (q['text'] ?? '').toString().toLowerCase();
      final matchesSearch = text.contains(_searchQuery);
      if (!matchesSearch) return false;

      if (_questionCategoryFilter != "All" && q['category_slug'] != _questionCategoryFilter) return false;

      final qDiff = (q['difficulty'] ?? '').toString().toUpperCase();
      if (_questionDifficultyFilter != "All" && qDiff != _questionDifficultyFilter) return false;

      return true;
    }).toList();

    return Stack(
      children: [
        // Full screen height list view
        RefreshIndicator(
          color: AppConfig.primaryColor,
          edgeOffset: 160.0,
          onRefresh: () => admin.fetchAdminDashboard(),
          child: filtered.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 168.0, bottom: 96.0),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.question_mark_rounded, color: AppConfig.textMuted, size: 48),
                            const SizedBox(height: 12),
                            Text(
                              'No questions found.',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 168.0, bottom: 96.0),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final q = filtered[index];
                    final categoryName = admin.categories.firstWhere(
                      (cat) => cat['slug'] == q['category_slug'],
                      orElse: () => {'name': q['category_slug']},
                    )['name'];

                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      radius: 20,
                      child: InkWell(
                        onTap: () => _showQuestionDialog(existingQuestion: q),
                        borderRadius: BorderRadius.circular(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    q['text'] ?? '',
                                    maxLines: 3,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                      height: 1.3,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                GestureDetector(
                                  onTap: () => _confirmDeleteQuestion(q['id'], q['text']),
                                  child: Container(
                                    padding: const EdgeInsets.all(6),
                                    decoration: BoxDecoration(
                                      color: AppConfig.dangerColor.withOpacity(0.1),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.delete_outline_rounded,
                                      color: AppConfig.dangerColor,
                                      size: 18,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: AppConfig.primaryColor.withOpacity(0.1),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    categoryName,
                                    style: GoogleFonts.plusJakartaSans(
                                      color: AppConfig.primaryColor, 
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.amber.withOpacity(0.12),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    q['difficulty'] ?? 'MEDIUM',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 9,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.amber[800],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Floating Translucent Header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xCC111422) : const Color(0xCCF0F2F8),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                      width: 1.5,
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TactileInput(
                            labelText: 'Search Questions',
                            hintText: 'Search by formulation...',
                            prefixIcon: Icons.search_rounded,
                            controller: _searchController,
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Add Question Action Button
                        Container(
                          margin: const EdgeInsets.only(top: 20),
                          child: TactileCard(
                            radius: 9999,
                            padding: const EdgeInsets.all(12),
                            child: InkWell(
                              onTap: () => _showQuestionDialog(),
                              borderRadius: BorderRadius.circular(9999),
                              child: const Icon(
                                Icons.add_rounded,
                                color: AppConfig.primaryColor,
                                size: 24,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        // Category Filter Dropdown
                        Expanded(
                          child: Container(
                            decoration: AppConfig.neumorphicRecessedDecoration(isDark: isDark, radius: 9999),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            height: 48,
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _questionCategoryFilter,
                                isExpanded: true,
                                dropdownColor: isDark ? const Color(0xFF1B1E30) : Colors.white,
                                style: GoogleFonts.plusJakartaSans(
                                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _questionCategoryFilter = val;
                                    });
                                  }
                                },
                                items: [
                                  const DropdownMenuItem(value: "All", child: Text("All Topics")),
                                  ...admin.categories.map((cat) {
                                    return DropdownMenuItem(
                                      value: cat['slug'].toString(),
                                      child: Text(cat['name'] ?? ''),
                                    );
                                  }).toList(),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        // Difficulty Filter Dropdown
                        Expanded(
                          child: Container(
                            decoration: AppConfig.neumorphicRecessedDecoration(isDark: isDark, radius: 9999),
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            height: 48,
                            child: DropdownButtonHideUnderline(
                              child: DropdownButton<String>(
                                value: _questionDifficultyFilter,
                                isExpanded: true,
                                dropdownColor: isDark ? const Color(0xFF1B1E30) : Colors.white,
                                style: GoogleFonts.plusJakartaSans(
                                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                                onChanged: (val) {
                                  if (val != null) {
                                    setState(() {
                                      _questionDifficultyFilter = val;
                                    });
                                  }
                                },
                                items: const [
                                  DropdownMenuItem(value: "All", child: Text("All Difficulties")),
                                  DropdownMenuItem(value: "EASY", child: Text("Easy")),
                                  DropdownMenuItem(value: "MEDIUM", child: Text("Medium")),
                                  DropdownMenuItem(value: "HARD", child: Text("Hard")),
                                ],
                              ),
                            ),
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
      ],
    );
  }

  // ── TAB 3: RECRUITER TIMED CHALLENGES ──
  Widget _buildEventsTab(AdminProvider admin, bool isDark) {
    final filtered = admin.allEvents.where((ev) {
      final String title = (ev['title'] ?? '').toString().toLowerCase();
      final String host = (ev['recruiter_username'] ?? '').toString().toLowerCase();
      return title.contains(_searchQuery) || host.contains(_searchQuery);
    }).toList();

    return Stack(
      children: [
        // Full screen height list view
        RefreshIndicator(
          color: AppConfig.primaryColor,
          edgeOffset: 102.0,
          onRefresh: () => admin.fetchAdminDashboard(),
          child: filtered.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 110.0, bottom: 96.0),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.event_busy_rounded, color: AppConfig.textMuted, size: 48),
                            const SizedBox(height: 12),
                            Text(
                              'No recruiter challenges scheduled.',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 110.0, bottom: 96.0),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final ev = filtered[index];
                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(6),
                      radius: 24,
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: AppConfig.secondaryColor,
                          child: Icon(Icons.business_rounded, color: Colors.white, size: 20),
                        ),
                        title: Text(
                          ev['title'] ?? '',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Host: ${ev['recruiter_username']} | Company: ${ev['company_name']}',
                                style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 11),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Duration: ${ev['duration_minutes']}m | Questions: ${ev['questions']?.length ?? 0}',
                                style: GoogleFonts.plusJakartaSans(color: AppConfig.primaryColor, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ],
                          ),
                        ),
                        trailing: IconButton(
                          onPressed: () => _confirmCancelEvent(ev['id'], ev['title']),
                          icon: const Icon(Icons.cancel_outlined, color: AppConfig.dangerColor),
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Floating Translucent Header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xCC111422) : const Color(0xCCF0F2F8),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                      width: 1.5,
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TactileInput(
                      labelText: 'Search Timing Challenges',
                      hintText: 'Search by challenge or host recruiter...',
                      prefixIcon: Icons.search_rounded,
                      controller: _searchController,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── TAB 4: PRACTICE ATTEMPT HISTORY LOGS ──
  Widget _buildAttemptsTab(AdminProvider admin, bool isDark) {
    final filtered = admin.allAttempts.where((att) {
      final String user = (att['username'] ?? '').toString().toLowerCase();
      final String cat = (att['category_name'] ?? '').toString().toLowerCase();
      return user.contains(_searchQuery) || cat.contains(_searchQuery);
    }).toList();

    return Stack(
      children: [
        // Full screen height list view
        RefreshIndicator(
          color: AppConfig.primaryColor,
          edgeOffset: 102.0,
          onRefresh: () => admin.fetchAdminDashboard(),
          child: filtered.isEmpty
              ? ListView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 110.0, bottom: 96.0),
                  children: [
                    SizedBox(
                      height: MediaQuery.of(context).size.height * 0.5,
                      child: Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.assignment_turned_in_rounded, color: AppConfig.textMuted, size: 48),
                            const SizedBox(height: 12),
                            Text(
                              'No attempt logs recorded.',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                )
              : ListView.builder(
                  padding: const EdgeInsets.only(left: 20.0, right: 20.0, top: 110.0, bottom: 96.0),
                  itemCount: filtered.length,
                  itemBuilder: (context, index) {
                    final att = filtered[index];
                    final score = int.tryParse(att['score'].toString()) ?? 0;
                    final correct = score;
                    final total = int.tryParse(att['total_questions'].toString()) ?? 10;
                    final dateStr = att['completed_at'] ?? '';
                    final formattedDate = dateStr.length >= 16 ? dateStr.substring(0, 16).replaceAll('T', ' ') : dateStr;

                    return GlassCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(6),
                      radius: 20,
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: score >= 6 ? AppConfig.successColor.withOpacity(0.2) : AppConfig.dangerColor.withOpacity(0.2),
                          child: Icon(
                            score >= 6 ? Icons.check_circle_outline_rounded : Icons.highlight_off_rounded,
                            color: score >= 6 ? AppConfig.successColor : AppConfig.dangerColor,
                          ),
                        ),
                        title: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Flexible(
                              child: Text(
                                att['username'] ?? '',
                                style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              'Score: $correct/$total',
                              style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  color: score >= 6 ? AppConfig.successColor : AppConfig.dangerColor,
                                  fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text(
                              'Category: ${att['category_name']}',
                              style: GoogleFonts.plusJakartaSans(color: isDark ? AppConfig.textLight : AppConfig.textDark, fontSize: 11, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Finished: $formattedDate',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 10),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),

        // Floating Translucent Header
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: ClipRect(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
              child: Container(
                decoration: BoxDecoration(
                  color: isDark ? const Color(0xCC111422) : const Color(0xCCF0F2F8),
                  border: Border(
                    bottom: BorderSide(
                      color: isDark ? Colors.white.withOpacity(0.08) : Colors.black.withOpacity(0.05),
                      width: 1.5,
                    ),
                  ),
                ),
                padding: const EdgeInsets.fromLTRB(20.0, 8.0, 20.0, 16.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: TactileInput(
                            labelText: 'Search Attempts logs',
                            hintText: 'Search by candidate username...',
                            prefixIcon: Icons.search_rounded,
                            controller: _searchController,
                          ),
                        ),
                        const SizedBox(width: 12),
                        if (admin.allAttempts.isNotEmpty)
                          Container(
                            margin: const EdgeInsets.only(top: 20),
                            child: TactileCard(
                              radius: 9999,
                              padding: const EdgeInsets.all(12),
                              child: InkWell(
                                onTap: _confirmClearAttempts,
                                borderRadius: BorderRadius.circular(9999),
                                child: const Icon(
                                  Icons.delete_sweep_rounded,
                                  color: AppConfig.dangerColor,
                                  size: 24,
                                ),
                              ),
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
      ],
    );
  }

  Widget _buildSubToggleRow(String label, bool value, ValueChanged<bool> onChanged, bool isDark) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 12,
                fontWeight: FontWeight.w500,
                color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark.withOpacity(0.8),
              ),
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 28,
            child: Transform.scale(
              scale: 0.8,
              child: Switch(
                value: value,
                activeColor: AppConfig.primaryColor,
                onChanged: onChanged,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

