import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/auth_provider.dart';
import '../../providers/events_provider.dart';
import '../../providers/chat_provider.dart';

// Import recruiter sibling screens
import 'recruiter_events_screen.dart';
import 'inbox_screen.dart';
import 'chat_detail_screen.dart';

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
      const InboxScreen(),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Recruiter Portal', style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold)),
        actions: [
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
      body: children[_currentIndex],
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
          BottomNavigationBarItem(icon: Icon(Icons.people_outline), label: 'Candidates'),
          BottomNavigationBarItem(icon: Icon(Icons.event_note_outlined), label: 'Hiring Events'),
          BottomNavigationBarItem(icon: Icon(Icons.mail_outline), label: 'Inbox'),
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
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<EventsProvider>(context, listen: false).fetchTalentCandidates(),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Search Bar
            TextField(
              controller: _searchController,
              onChanged: (val) {
                setState(() {
                  _searchQuery = val.toLowerCase();
                });
              },
              decoration: InputDecoration(
                hintText: 'Search by username or interest field...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: isDark ? AppConfig.cardDark : Colors.grey[100],
              ),
            ),
            
            const SizedBox(height: 16),
            const Text(
              'Top Talent Pipeline',
              style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            
            Expanded(
              child: Consumer<EventsProvider>(
                builder: (context, provider, child) {
                  if (provider.isLoading && provider.candidatesList.isEmpty) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  // Filter list
                  final list = provider.candidatesList.where((cand) {
                    final username = cand.username.toLowerCase();
                    final field = cand.interestedField.toLowerCase();
                    return username.contains(_searchQuery) || field.contains(_searchQuery);
                  }).toList();

                  if (list.isEmpty) {
                    return const Center(
                      child: Text('No candidates matching criteria.', style: TextStyle(color: AppConfig.textMuted)),
                    );
                  }

                  return ListView.builder(
                    itemCount: list.length,
                    itemBuilder: (context, index) {
                      final cand = list[index];
                      
                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: CircleAvatar(
                            backgroundColor: AppConfig.primaryColor,
                            backgroundImage: cand.avatarUrl != null ? NetworkImage(cand.avatarUrl!) : null,
                            child: cand.avatarUrl == null
                                ? Text(cand.username[0].toUpperCase(), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold))
                                : null,
                          ),
                          title: Text(
                            cand.username,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  cand.interestedField.isNotEmpty ? cand.interestedField : 'General',
                                  style: const TextStyle(fontSize: 12, color: AppConfig.primaryColor, fontWeight: FontWeight.bold),
                                ),
                                Text(
                                  'Level ${cand.level} (XP: ${cand.exp})',
                                  style: const TextStyle(fontSize: 11, color: AppConfig.textMuted),
                                ),
                              ],
                            ),
                          ),
                          trailing: const Icon(Icons.arrow_forward_ios, size: 14),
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
      builder: (context) => Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: isDark ? AppConfig.bgDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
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
                      ? Text(cand.username[0].toUpperCase(), style: const TextStyle(fontSize: 24, color: Colors.white, fontWeight: FontWeight.bold))
                      : null,
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(cand.username, style: const TextStyle(fontFamily: 'Outfit', fontSize: 20, fontWeight: FontWeight.bold)),
                      Text(cand.email, style: const TextStyle(color: AppConfig.textMuted, fontSize: 13)),
                    ],
                  ),
                )
              ],
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 16),
            _buildDetailRow('Field of Interest', cand.interestedField.isNotEmpty ? cand.interestedField : 'Not set'),
            const SizedBox(height: 10),
            _buildDetailRow('Status', cand.currentStatus.isNotEmpty ? cand.currentStatus : 'Not set'),
            const SizedBox(height: 10),
            _buildDetailRow('Institution / Org', cand.organization.isNotEmpty ? cand.organization : 'Not set'),
            const SizedBox(height: 10),
            _buildDetailRow('Aptitude Level', 'Level ${cand.level} (${cand.exp} XP)'),
            const SizedBox(height: 32),
            ElevatedButton.icon(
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
              icon: const Icon(Icons.chat_bubble_outline, color: Colors.white),
              label: const Text('Start Message Thread', style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppConfig.primaryColor,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(String title, String val) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(title, style: const TextStyle(color: AppConfig.textMuted, fontSize: 13)),
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
      ],
    );
  }
}
