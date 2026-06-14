import 'dart:io';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/jobs_provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import '../../models/user_model.dart';
import '../../services/local_db.dart';
import 'chat_detail_screen.dart';
import '../candidate/pdf_viewer_screen.dart';
import '../candidate/image_viewer_screen.dart';

class RecruiterJobsTab extends StatefulWidget {
  const RecruiterJobsTab({Key? key}) : super(key: key);

  @override
  State<RecruiterJobsTab> createState() => _RecruiterJobsTabState();
}

class _RecruiterJobsTabState extends State<RecruiterJobsTab> {
  final _titleController = TextEditingController();
  final _companyController = TextEditingController();
  final _locationController = TextEditingController();
  final _salaryController = TextEditingController();
  final _criteriaController = TextEditingController();
  final _descController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<JobsProvider>(context, listen: false).fetchJobs();
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUser != null) {
        _companyController.text = auth.currentUser!.organization;
      }
    });
  }

  @override
  void dispose() {
    _titleController.dispose();
    _companyController.dispose();
    _locationController.dispose();
    _salaryController.dispose();
    _criteriaController.dispose();
    _descController.dispose();
    super.dispose();
  }

  String _formatPostedDate(DateTime date) {
    final diff = DateTime.now().difference(date);
    if (diff.inDays == 0) {
      if (diff.inHours == 0) {
        return 'Posted just now';
      }
      return 'Posted ${diff.inHours}h ago';
    }
    return 'Posted ${diff.inDays}d ago';
  }

  void _openPostJobSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    // Auto-fill company if possible
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.currentUser != null && _companyController.text.isEmpty) {
      _companyController.text = auth.currentUser!.organization;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: EdgeInsets.only(
              left: 24, 
              right: 24, 
              top: 24, 
              bottom: 24 + MediaQuery.of(context).viewInsets.bottom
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
                    'Post New Job Opening',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20, 
                      fontWeight: FontWeight.bold, 
                      color: isDark ? AppConfig.textLight : AppConfig.textDark
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  TactileInput(
                    labelText: 'Job Title',
                    hintText: 'e.g. Associate Software Engineer',
                    controller: _titleController,
                  ),
                  const SizedBox(height: 16),
                  
                  TactileInput(
                    labelText: 'Company / Organization',
                    hintText: 'e.g. Google Inc.',
                    controller: _companyController,
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(
                        child: TactileInput(
                          labelText: 'Location',
                          hintText: 'e.g. Bangalore (Hybrid)',
                          controller: _locationController,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TactileInput(
                          labelText: 'Salary Range',
                          hintText: 'e.g. ₹15L - ₹20L / yr',
                          controller: _salaryController,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  TactileInput(
                    labelText: 'Eligibility Criteria',
                    hintText: 'e.g. Minimum CGPA 8.0, and Level 3+ on platform',
                    controller: _criteriaController,
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  
                  TactileInput(
                    labelText: 'Job Description',
                    hintText: 'Role details, duties, and responsibilities...',
                    controller: _descController,
                    maxLines: 4,
                  ),
                  const SizedBox(height: 28),
                  
                  TactileButton(
                    text: 'Post Job Listing',
                    onPressed: _submitJobPost,
                    icon: Icons.add_business_outlined,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submitJobPost() async {
    final title = _titleController.text.trim();
    final company = _companyController.text.trim();
    final location = _locationController.text.trim();
    final salary = _salaryController.text.trim();
    final criteria = _criteriaController.text.trim();
    final desc = _descController.text.trim();

    if (title.isEmpty || company.isEmpty || location.isEmpty || salary.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please fill out all core fields.')),
      );
      return;
    }

    final success = await Provider.of<JobsProvider>(context, listen: false).postJob(
      title: title,
      company: company,
      location: location,
      salary: salary,
      criteria: criteria.isEmpty ? 'None specified.' : criteria,
      description: desc.isEmpty ? 'No description provided.' : desc,
    );

    if (mounted) {
      Navigator.pop(context); // Close sheet
      if (success) {
        _titleController.clear();
        _locationController.clear();
        _salaryController.clear();
        _criteriaController.clear();
        _descController.clear();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Job posted successfully!'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to post job.')),
        );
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

  void _showCandidateProfile(String username) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    // Fetch candidate profile from usersBox
    final userRecord = LocalDatabase().usersBox.get(username);
    if (userRecord == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Candidate profile not found.')),
      );
      return;
    }

    final candidate = UserModel.fromJson(Map<String, dynamic>.from(userRecord));

    // Fetch candidate certificates
    final List<Map<String, dynamic>> candidateCerts = [];
    final userItemsBox = LocalDatabase().userItemsBox;
    for (var key in userItemsBox.keys) {
      final item = userItemsBox.get(key);
      if (item != null && item['username'] == username && item['type'] == 'CERTIFICATE') {
        candidateCerts.add(Map<String, dynamic>.from(item));
      }
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
        title: Row(
          children: [
            CircleAvatar(
              backgroundColor: AppConfig.primaryColor.withOpacity(0.15),
              radius: 20,
              child: Text(
                candidate.username[0].toUpperCase(),
                style: GoogleFonts.plusJakartaSans(
                  color: AppConfig.primaryColor,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    candidate.username,
                    style: GoogleFonts.plusJakartaSans(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: isDark ? AppConfig.textLight : AppConfig.textDark,
                    ),
                  ),
                  Text(
                    candidate.email,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      color: AppConfig.textMuted,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Stats Card
                TactileCard(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  radius: 16,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatColumn('LEVEL', candidate.level.toString()),
                      _buildStatColumn('XP', candidate.exp.toString()),
                      _buildStatColumn('COINS', candidate.coins.toString()),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Details Section
                Text(
                  'Bio & Details',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.info_outline, 'Status', candidate.currentStatus.isNotEmpty ? candidate.currentStatus : 'Not set', isDark),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.business_rounded, 'Organization', candidate.organization.isNotEmpty ? candidate.organization : 'Not set', isDark),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.star_outline, 'Dream Job', candidate.interestedField.isNotEmpty ? candidate.interestedField : 'Not set', isDark),
                const SizedBox(height: 16),

                // Social Links Section
                Text(
                  'Social Platforms',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.link, 'LinkedIn', candidate.linkedinUrl != null && candidate.linkedinUrl!.isNotEmpty ? candidate.linkedinUrl! : 'Not set', isDark),
                const SizedBox(height: 8),
                _buildInfoRow(Icons.code_rounded, 'GitHub', candidate.githubUrl != null && candidate.githubUrl!.isNotEmpty ? candidate.githubUrl! : 'Not set', isDark),
                const SizedBox(height: 20),

                // Certificates Section
                Text(
                  'Certificates (${candidateCerts.length})',
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                if (candidateCerts.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8.0),
                    child: Text(
                      'No certificates uploaded.',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        color: AppConfig.textMuted,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  )
                else
                  ...candidateCerts.map((cert) => GestureDetector(
                        onTap: () => _viewCertificate(cert),
                        child: TactileCard(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          radius: 12,
                          child: Row(
                            children: [
                              const Icon(Icons.card_membership, color: AppConfig.primaryColor, size: 20),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      cert['title'] ?? '',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                      ),
                                    ),
                                    Text(
                                      cert['uploaded_at'] != null && cert['uploaded_at'].toString().length >= 10
                                          ? 'Uploaded: ${cert['uploaded_at'].toString().substring(0, 10)}'
                                          : 'Uploaded recently',
                                      style: GoogleFonts.plusJakartaSans(
                                        fontSize: 9,
                                        color: AppConfig.textMuted,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      )).toList(),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Back',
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

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 9,
            fontWeight: FontWeight.bold,
            color: AppConfig.textMuted,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 16,
            fontWeight: FontWeight.w800,
            color: AppConfig.primaryColor,
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, bool isDark) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 14, color: AppConfig.primaryColor),
        const SizedBox(width: 6),
        Text(
          '$label: ',
          style: GoogleFonts.plusJakartaSans(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: isDark ? AppConfig.textLight.withOpacity(0.7) : AppConfig.textDark.withOpacity(0.7),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: isDark ? AppConfig.textLight : AppConfig.textDark,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCompactActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppConfig.primaryColor.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: AppConfig.primaryColor),
            const SizedBox(width: 4),
            Text(
              label,
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: AppConfig.primaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showJobApplicants(JobModel job) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        title: Text(
          'Applicants - ${job.title}',
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            color: isDark ? AppConfig.textLight : AppConfig.textDark,
          ),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: job.applicants.isEmpty
              ? Center(
                  child: Text(
                    'No candidates have applied yet.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppConfig.textMuted,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              : ListView.builder(
                  itemCount: job.applicants.length,
                  itemBuilder: (itemCtx, index) {
                    final username = job.applicants[index];
                    return TactileCard(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      radius: 16,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          CircleAvatar(
                            backgroundColor: AppConfig.primaryColor.withOpacity(0.15),
                            radius: 18,
                            child: Text(
                              username[0].toUpperCase(),
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.primaryColor,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              username,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                  fontWeight: FontWeight.bold,
                                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          _buildCompactActionButton(
                            icon: Icons.person_outline,
                            label: 'Profile',
                            onTap: () {
                              _showCandidateProfile(username);
                            },
                          ),
                          const SizedBox(width: 6),
                          _buildCompactActionButton(
                            icon: Icons.chat_bubble_outline,
                            label: 'Chat',
                            onTap: () async {
                              Navigator.pop(dialogContext); // Close dialog
                              final chatProv = Provider.of<ChatProvider>(context, listen: false);
                              final convId = await chatProv.startChat(username);
                              if (mounted && convId != null) {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => ChatDetailScreen(
                                      conversationId: convId,
                                      otherUsername: username,
                                    ),
                                  ),
                                );
                              }
                            },
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: Text(
              'Close',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textMuted),
            ),
          ),
        ],
      ),
    );
  }

  void _deleteJob(int jobId) async {
    final jobsProv = Provider.of<JobsProvider>(context, listen: false);
    final ok = await jobsProv.deleteJob(jobId);
    if (mounted && ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Job listing deleted.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = Provider.of<AuthProvider>(context);
    final currentRecruiter = auth.currentUser?.username ?? 'recruiter';

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Consumer<JobsProvider>(
        builder: (context, jobsProv, child) {
          final recruiterJobs = jobsProv.jobs.where((j) => j.recruiter == currentRecruiter).toList();

          if (jobsProv.isLoading && recruiterJobs.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppConfig.primaryColor));
          }

          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        'Active Job Openings',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 18, 
                          fontWeight: FontWeight.bold, 
                          color: isDark ? AppConfig.textLight : AppConfig.textDark
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: _openPostJobSheet,
                      icon: const Icon(Icons.add, color: AppConfig.primaryColor),
                      label: Text(
                        'New Job',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold, 
                          color: AppConfig.primaryColor
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                Expanded(
                  child: recruiterJobs.isEmpty
                      ? Center(
                          child: Text(
                            'No job openings created yet.',
                            style: GoogleFonts.plusJakartaSans(
                              color: AppConfig.textMuted,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        )
                      : ListView.builder(
                          itemCount: recruiterJobs.length,
                          padding: const EdgeInsets.only(bottom: 100),
                          itemBuilder: (context, index) {
                            final job = recruiterJobs[index];
                            final applicantCount = job.applicants.length;

                            return TactileCard(
                              margin: const EdgeInsets.only(bottom: 14),
                              padding: const EdgeInsets.all(16),
                              radius: 30,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          job.title,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 16,
                                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        _formatPostedDate(job.postedAt),
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 10,
                                          color: AppConfig.textMuted,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Location: ${job.location} | Salary: ${job.salary}',
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 12,
                                      color: AppConfig.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      GestureDetector(
                                        onTap: () => _showJobApplicants(job),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                          decoration: BoxDecoration(
                                            color: AppConfig.primaryColor.withOpacity(0.12),
                                            borderRadius: BorderRadius.circular(12),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(Icons.people_alt_outlined, size: 14, color: AppConfig.primaryColor),
                                              const SizedBox(width: 6),
                                              Text(
                                                '$applicantCount Applicant${applicantCount == 1 ? "" : "s"}',
                                                style: GoogleFonts.plusJakartaSans(
                                                  color: AppConfig.primaryColor,
                                                  fontSize: 11,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                      IconButton(
                                        constraints: const BoxConstraints(),
                                        padding: EdgeInsets.zero,
                                        onPressed: () => _deleteJob(job.id),
                                        icon: const Icon(Icons.delete_outline, color: Colors.redAccent, size: 20),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
