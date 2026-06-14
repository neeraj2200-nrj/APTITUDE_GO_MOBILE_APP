import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/jobs_provider.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';

class CandidateJobsTab extends StatefulWidget {
  const CandidateJobsTab({Key? key}) : super(key: key);

  @override
  State<CandidateJobsTab> createState() => _CandidateJobsTabState();
}

class _CandidateJobsTabState extends State<CandidateJobsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<JobsProvider>(context, listen: false).fetchJobs();
    });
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

  void _showJobDetails(JobModel job) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    final username = authProvider.currentUser?.username ?? 'candidate';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Consumer<JobsProvider>(
        builder: (context, jobsProv, child) {
          // Re-fetch the current state of this job in case of updates
          final currentJob = jobsProv.jobs.firstWhere((j) => j.id == job.id, orElse: () => job);
          final hasApplied = currentJob.applicants.contains(username);

          return ClipRRect(
            borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
              child: Container(
                padding: EdgeInsets.only(
                  left: 24,
                  right: 24,
                  top: 24,
                  bottom: 24 + MediaQuery.of(context).viewInsets.bottom,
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
                  physics: const BouncingScrollPhysics(),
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
                      
                      // Title
                      Text(
                        currentJob.title,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      
                      // Company & Location
                      Row(
                        children: [
                          const Icon(Icons.business_rounded, size: 16, color: AppConfig.primaryColor),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              currentJob.company,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Icon(Icons.location_on_outlined, size: 16, color: AppConfig.textMuted),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              currentJob.location,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppConfig.textMuted,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      
                      // Salary Info Card
                      TactileCard(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                        radius: 16,
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppConfig.primaryColor.withOpacity(0.12),
                                shape: BoxShape.circle,
                              ),
                              child: const Icon(Icons.monetization_on_outlined, color: AppConfig.primaryColor, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Salary / Package',
                                    style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    currentJob.salary,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: AppConfig.primaryColor,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      // Criteria Section
                      Text(
                        'Eligibility Criteria',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currentJob.criteria,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                          color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark.withOpacity(0.8),
                        ),
                      ),
                      const SizedBox(height: 20),
                      
                      // Description Section
                      Text(
                        'Job Description',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        currentJob.description,
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 13,
                          height: 1.5,
                          fontWeight: FontWeight.w500,
                          color: isDark ? AppConfig.textLight.withOpacity(0.8) : AppConfig.textDark.withOpacity(0.8),
                        ),
                      ),
                      const SizedBox(height: 32),
                      
                      // Apply Button
                      TactileButton(
                        text: hasApplied ? 'Applied' : 'Apply Now',
                        onPressed: hasApplied
                            ? null
                            : () async {
                                final success = await Provider.of<JobsProvider>(context, listen: false).applyForJob(currentJob.id);
                                if (success && mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text('Successfully applied for ${currentJob.title} at ${currentJob.company}!'),
                                      backgroundColor: Colors.green,
                                    ),
                                  );
                                  Navigator.pop(context); // Close details
                                }
                              },
                        icon: hasApplied ? Icons.check_circle : Icons.send,
                        isPrimary: !hasApplied,
                      ),
                      const SizedBox(height: 12),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<JobsProvider>(context, listen: false).fetchJobs(),
      child: Consumer<JobsProvider>(
        builder: (context, jobsProv, child) {
          if (jobsProv.isLoading && jobsProv.jobs.isEmpty) {
            return const Center(child: CircularProgressIndicator(color: AppConfig.primaryColor));
          }

          if (jobsProv.jobs.isEmpty) {
            return SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: SizedBox(
                height: MediaQuery.of(context).size.height * 0.7,
                child: Center(
                  child: Text(
                    'No active job openings at the moment.',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppConfig.textMuted,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            );
          }

          return ListView.builder(
            itemCount: jobsProv.jobs.length,
            padding: const EdgeInsets.only(left: 20, right: 20, top: 16, bottom: 100),
            itemBuilder: (context, index) {
              final job = jobsProv.jobs[index];
              return TactileCard(
                margin: const EdgeInsets.only(bottom: 16),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
                radius: 30,
                child: InkWell(
                  onTap: () => _showJobDetails(job),
                  borderRadius: BorderRadius.circular(30),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppConfig.primaryColor.withOpacity(0.12),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.work_outline, color: AppConfig.primaryColor, size: 24),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              job.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              job.company,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: isDark ? AppConfig.textLight.withOpacity(0.7) : AppConfig.textDark.withOpacity(0.7),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Wrap(
                              spacing: 12,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      const WidgetSpan(
                                        child: Icon(Icons.location_on_outlined, size: 12, color: AppConfig.textMuted),
                                        alignment: PlaceholderAlignment.middle,
                                      ),
                                      const WidgetSpan(child: SizedBox(width: 4)),
                                      TextSpan(
                                        text: job.location,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          color: AppConfig.textMuted,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                Text.rich(
                                  TextSpan(
                                    children: [
                                      const WidgetSpan(
                                        child: Icon(Icons.monetization_on_outlined, size: 12, color: AppConfig.primaryColor),
                                        alignment: PlaceholderAlignment.middle,
                                      ),
                                      const WidgetSpan(child: SizedBox(width: 4)),
                                      TextSpan(
                                        text: job.salary,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 11,
                                          color: AppConfig.primaryColor,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ],
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          Text(
                            _formatPostedDate(job.postedAt),
                            style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 8),
                          Icon(Icons.arrow_forward_ios, size: 12, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
