import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/events_provider.dart';
import '../../providers/jobs_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';

class RecruiterProfileTab extends StatefulWidget {
  const RecruiterProfileTab({Key? key}) : super(key: key);

  @override
  State<RecruiterProfileTab> createState() => _RecruiterProfileTabState();
}

class _RecruiterProfileTabState extends State<RecruiterProfileTab> {
  final _orgController = TextEditingController();
  final _focusController = TextEditingController();
  final _linkedinController = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final auth = Provider.of<AuthProvider>(context, listen: false);
      if (auth.currentUser != null) {
        _orgController.text = auth.currentUser!.organization;
        _focusController.text = auth.currentUser!.hiringFocus;
        _linkedinController.text = auth.currentUser!.linkedinUrl ?? '';
      }
      Provider.of<EventsProvider>(context, listen: false).fetchRecruiterEvents();
      Provider.of<EventsProvider>(context, listen: false).fetchTalentCandidates();
      Provider.of<JobsProvider>(context, listen: false).fetchJobs();
    });
  }

  @override
  void dispose() {
    _orgController.dispose();
    _focusController.dispose();
    _linkedinController.dispose();
    super.dispose();
  }

  void _openEditProfileSheet() {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final auth = Provider.of<AuthProvider>(context, listen: false);
    
    if (auth.currentUser != null) {
      _orgController.text = auth.currentUser!.organization;
      _focusController.text = auth.currentUser!.hiringFocus;
      _linkedinController.text = auth.currentUser!.linkedinUrl ?? '';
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
                    'Edit Company Profile',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 20, 
                      fontWeight: FontWeight.bold, 
                      color: isDark ? AppConfig.textLight : AppConfig.textDark
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  TactileInput(
                    labelText: 'Company / Organization Name',
                    hintText: 'e.g. Google LLC',
                    controller: _orgController,
                  ),
                  const SizedBox(height: 16),
                  
                  TactileInput(
                    labelText: 'Hiring Focus Areas',
                    hintText: 'e.g. Flutter, Full-stack, Machine Learning',
                    controller: _focusController,
                  ),
                  const SizedBox(height: 16),
                  
                  TactileInput(
                    labelText: 'LinkedIn URL',
                    hintText: 'e.g. https://linkedin.com/company/google',
                    controller: _linkedinController,
                  ),
                  const SizedBox(height: 28),
                  
                  TactileButton(
                    text: 'Save Details',
                    onPressed: _submitEditProfile,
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

  void _submitEditProfile() async {
    final org = _orgController.text.trim();
    final focus = _focusController.text.trim();
    final linkedin = _linkedinController.text.trim();

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.editProfile({
      'organization': org,
      'hiring_focus': focus,
      'linkedin_url': linkedin,
    });

    if (mounted) {
      Navigator.pop(context); // Close sheet
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Company profile updated successfully!'), backgroundColor: Colors.green),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(auth.errorMessage ?? 'Failed to update profile.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Consumer3<AuthProvider, EventsProvider, JobsProvider>(
      builder: (context, auth, events, jobs, child) {
        final user = auth.currentUser;
        if (user == null) {
          return const Center(child: CircularProgressIndicator(color: AppConfig.primaryColor));
        }

        final recruiterJobsCount = jobs.jobs.where((j) => j.recruiter == user.username).length;
        final hostedEventsCount = events.recruiterEvents.length;
        final totalTalentCount = events.candidatesList.length;

        return RefreshIndicator(
          onRefresh: () async {
            await auth.fetchProfile();
            await events.fetchRecruiterEvents();
            await events.fetchTalentCandidates();
            await jobs.fetchJobs();
          },
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Profile header Card (Glass Card)
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: AppConfig.primaryColor,
                        child: Text(
                          user.organization.isNotEmpty
                              ? user.organization[0].toUpperCase()
                              : user.username[0].toUpperCase(),
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 28,
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      const SizedBox(width: 20),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              user.organization.isNotEmpty ? user.organization : 'Add Company Name',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              user.email,
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.textMuted,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: AppConfig.primaryColor.withOpacity(0.12),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Recruiter Account',
                                style: GoogleFonts.plusJakartaSans(
                                  color: AppConfig.primaryColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Statistics Section (3 columns)
                Text(
                  'Hiring Performance Statistics',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TactileCard(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        radius: 20,
                        child: Column(
                          children: [
                            const Icon(Icons.people_outline, color: AppConfig.primaryColor, size: 24),
                            const SizedBox(height: 8),
                            Text(
                              totalTalentCount.toString(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Sourced Talent',
                              style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TactileCard(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        radius: 20,
                        child: Column(
                          children: [
                            const Icon(Icons.event_note_outlined, color: Colors.orangeAccent, size: 24),
                            const SizedBox(height: 8),
                            Text(
                              hostedEventsCount.toString(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Hosted Tests',
                              style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TactileCard(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        radius: 20,
                        child: Column(
                          children: [
                            const Icon(Icons.work_outline, color: Colors.green, size: 24),
                            const SizedBox(height: 8),
                            Text(
                              recruiterJobsCount.toString(),
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Active Jobs',
                              style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Company Details Card
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Company Details',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _openEditProfileSheet,
                      icon: const Icon(Icons.edit, size: 14, color: AppConfig.primaryColor),
                      label: Text(
                        'Edit',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold, 
                          color: AppConfig.primaryColor,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                TactileCard(
                  padding: const EdgeInsets.all(20),
                  radius: 24,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _buildProfileRow('Hiring Focus', user.hiringFocus.isNotEmpty ? user.hiringFocus : 'Not specified', isDark),
                      const Divider(height: 24, color: Colors.white12),
                      _buildProfileRow('LinkedIn URL', (user.linkedinUrl ?? '').isNotEmpty ? user.linkedinUrl! : 'Not linked', isDark, isLink: (user.linkedinUrl ?? '').isNotEmpty),
                      const Divider(height: 24, color: Colors.white12),
                      _buildProfileRow('Username ID', '@${user.username}', isDark),
                    ],
                  ),
                ),
                const SizedBox(height: 100),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileRow(String label, String value, bool isDark, {bool isLink = false}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppConfig.textMuted, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: GoogleFonts.plusJakartaSans(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isLink
                ? AppConfig.primaryColor
                : (isDark ? AppConfig.textLight : AppConfig.textDark),
          ),
        ),
      ],
    );
  }
}
