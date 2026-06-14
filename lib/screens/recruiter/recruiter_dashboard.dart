import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/events_provider.dart';
import '../../providers/chat_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';

// Import recruiter sibling screens
import 'recruiter_events_screen.dart';
import 'inbox_screen.dart';
import 'chat_detail_screen.dart';
import 'recruiter_jobs_tab.dart';
import 'recruiter_profile_tab.dart';

class RecruiterDashboard extends StatefulWidget {
  const RecruiterDashboard({Key? key}) : super(key: key);

  @override
  State<RecruiterDashboard> createState() => _RecruiterDashboardState();
}

class _RecruiterDashboardState extends State<RecruiterDashboard> {
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EventsProvider>(context, listen: false).fetchTalentCandidates();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final List<Widget> children = [
      const RecruiterCandidatesTab(),
      const RecruiterEventsTab(),
      const RecruiterJobsTab(),
      const InboxScreen(),
      const RecruiterProfileTab(),
    ];

    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        title: Text(
          'Recruiter Portal',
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
          Positioned.fill(
            child: CustomPaint(
              painter: EtherealPainter(isDark: isDark),
            ),
          ),
          Positioned.fill(
            child: children[_currentIndex],
          ),
          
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
                            key: const ValueKey('candidates'),
                            isSelected: _currentIndex == 0,
                            outlineIcon: Icons.people_outline,
                            filledIcon: Icons.people,
                            label: 'Candidates',
                            onTap: () => setState(() => _currentIndex = 0),
                          ),
                        ),
                        Expanded(
                          child: AnimatedNavItem(
                            key: const ValueKey('events'),
                            isSelected: _currentIndex == 1,
                            outlineIcon: Icons.event_note_outlined,
                            filledIcon: Icons.event_note,
                            label: 'Events',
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
                            key: const ValueKey('inbox'),
                            isSelected: _currentIndex == 3,
                            outlineIcon: Icons.mail_outline,
                            filledIcon: Icons.mail,
                            label: 'Inbox',
                            onTap: () => setState(() => _currentIndex = 3),
                          ),
                        ),
                        Expanded(
                          child: AnimatedNavItem(
                            key: const ValueKey('profile'),
                            isSelected: _currentIndex == 4,
                            outlineIcon: Icons.business_outlined,
                            filledIcon: Icons.business,
                            label: 'Company',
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

// ── CANDIDATES SEARCH TAB CONTENT ──

class RecruiterCandidatesTab extends StatefulWidget {
  const RecruiterCandidatesTab({Key? key}) : super(key: key);

  @override
  State<RecruiterCandidatesTab> createState() => _RecruiterCandidatesTabState();
}

class _RecruiterCandidatesTabState extends State<RecruiterCandidatesTab> {
  final _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<EventsProvider>(context, listen: false).fetchTalentCandidates(),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search Bar (Hollowed Recessed Style)
            Container(
              decoration: AppConfig.neumorphicRecessedDecoration(isDark: isDark, radius: 9999),
              child: TextField(
                controller: _searchController,
                onChanged: (val) {
                  setState(() {
                    _searchQuery = val.toLowerCase();
                  });
                },
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 14,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
                decoration: InputDecoration(
                  hintText: 'Search by username or interest field...',
                  hintStyle: GoogleFonts.plusJakartaSans(
                    color: isDark ? Colors.white30 : Colors.black38,
                  ),
                  prefixIcon: const Icon(Icons.search, color: AppConfig.primaryColor),
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(9999),
                    borderSide: const BorderSide(color: AppConfig.primaryColor, width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                ),
              ),
            ),
            
            const SizedBox(height: 20),
            Text(
              'Top Talent Pipeline',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? AppConfig.textLight : AppConfig.textDark,
              ),
            ),
            const SizedBox(height: 12),
            
            Expanded(
              child: Consumer<EventsProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading && provider.candidatesList.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final list = provider.candidatesList.where((cand) {
                    final username = cand.username.toLowerCase();
                    final field = cand.interestedField.toLowerCase();
                    return username.contains(_searchQuery) || field.contains(_searchQuery);
                  }).toList();

                  if (list.isEmpty) {
                    return Center(
                      child: Text(
                        'No candidates matching criteria.', 
                        style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: list.length,
                    padding: const EdgeInsets.only(bottom: 100),
                    itemBuilder: (context, index) {
                      final cand = list[index];
                      
                      return TactileCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(4),
                        radius: 30,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: AppConfig.primaryColor,
                            backgroundImage: cand.avatarUrl != null ? NetworkImage(cand.avatarUrl!) : null,
                            child: cand.avatarUrl == null
                                ? Text(
                                    cand.username[0].toUpperCase(), 
                                    style: GoogleFonts.plusJakartaSans(color: Colors.white, fontWeight: FontWeight.bold),
                                  )
                                : null,
                          ),
                          title: Text(
                            cand.username,
                            style: GoogleFonts.plusJakartaSans(
                              fontWeight: FontWeight.bold,
                              color: isDark ? AppConfig.textLight : AppConfig.textDark,
                            ),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 6.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cand.interestedField.isNotEmpty ? cand.interestedField : 'General',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppConfig.primaryColor, fontWeight: FontWeight.bold),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Level ${cand.level} (XP: ${cand.exp})',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          trailing: Icon(Icons.arrow_forward_ios, size: 14, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                          onTap: () => _showCandidateDetails(cand),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCandidateDetails(dynamic cand) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 30, sigmaY: 30),
          child: Container(
            padding: const EdgeInsets.all(24),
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
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 30,
                        backgroundColor: AppConfig.primaryColor,
                        backgroundImage: cand.avatarUrl != null ? NetworkImage(cand.avatarUrl!) : null,
                        child: cand.avatarUrl == null
                            ? Text(
                                cand.username[0].toUpperCase(), 
                                style: GoogleFonts.plusJakartaSans(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold),
                              )
                            : null,
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              cand.username, 
                              style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                            ),
                            Text(
                              cand.email, 
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13, fontWeight: FontWeight.w500),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                  const SizedBox(height: 24),
                  const Divider(color: Colors.white24),
                  const SizedBox(height: 16),
                  _buildDetailRow('Field of Interest', cand.interestedField.isNotEmpty ? cand.interestedField : 'Not set', isDark),
                  const SizedBox(height: 12),
                  _buildDetailRow('Status', cand.currentStatus.isNotEmpty ? cand.currentStatus : 'Not set', isDark),
                  const SizedBox(height: 12),
                  _buildDetailRow('Institution / Org', cand.organization.isNotEmpty ? cand.organization : 'Not set', isDark),
                  const SizedBox(height: 12),
                  _buildDetailRow('Aptitude Level', 'Level ${cand.level} (${cand.exp} XP)', isDark),
                  const SizedBox(height: 32),
                  TactileButton(
                    text: 'Start Message Thread',
                    onPressed: () async {
                      Navigator.pop(context); // Close bottom sheet
                      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
                      final convId = await chatProvider.startChat(cand.username);
                      if (mounted && convId != null) {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => ChatDetailScreen(conversationId: convId, otherUsername: cand.username),
                          ),
                        );
                      }
                    },
                    icon: Icons.chat_bubble_outline,
                  ),
                  const SizedBox(height: 10),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailRow(String title, String val, bool isDark) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title, 
          style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13, fontWeight: FontWeight.w500),
        ),
        Text(
          val, 
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold, 
            fontSize: 13,
            color: isDark ? AppConfig.textLight : AppConfig.textDark,
          ),
        ),
      ],
    );
  }
}
