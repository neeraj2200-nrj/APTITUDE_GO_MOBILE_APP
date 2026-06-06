import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/events_provider.dart';
import 'event_detail_screen.dart';

class EventsListScreen extends StatefulWidget {
  const EventsListScreen({Key? key}) : super(key: key);

  @override
  State<EventsListScreen> createState() => _EventsListScreenState();
}

class _EventsListScreenState extends State<EventsListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EventsProvider>(context, listen: false).fetchCandidateEvents();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<EventsProvider>(context, listen: false).fetchCandidateEvents(),
      child: Consumer<EventsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.candidateEvents.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return Scaffold(
            appBar: AppBar(
              title: const Text('Special Events', style: TextStyle(fontFamily: 'Outfit')),
              backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
              elevation: 0,
            ),
            body: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    'Recruitment Events',
                    style: TextStyle(fontFamily: 'Outfit', fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Participate in live hiring assessments hosted by companies directly.',
                    style: TextStyle(color: AppConfig.textMuted, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  
                  Expanded(
                    child: provider.candidateEvents.isEmpty
                        ? const Center(child: Text('No events active at the moment.', style: TextStyle(color: AppConfig.textMuted)))
                        : ListView.builder(
                            itemCount: provider.candidateEvents.length,
                            itemBuilder: (context, index) {
                              final event = provider.candidateEvents[index];
                              
                              return Container(
                                margin: const EdgeInsets.only(bottom: 12),
                                decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  title: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          event.title,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                      ),
                                      _buildStatusBadge(event),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 8.0),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Category: ${event.category}',
                                          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Duration: ${event.timeLimitSeconds ~/ 60} mins | Questions: ${event.totalQuestions}',
                                          style: const TextStyle(fontSize: 11, color: AppConfig.textMuted),
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          'Hosted by: ${event.recruiter}',
                                          style: const TextStyle(fontSize: 11, color: AppConfig.textMuted),
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) => EventDetailScreen(event: event),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatusBadge(dynamic event) {
    String text = 'UPCOMING';
    Color color = Colors.amber;
    
    if (event.completed) {
      text = 'COMPLETED';
      color = Colors.grey;
    } else if (event.isLive) {
      text = event.registered ? 'READY (LIVE)' : 'LIVE';
      color = Colors.green;
    } else if (event.registered) {
      text = 'REGISTERED';
      color = Colors.blue;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        text,
        style: TextStyle(color: color, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }
}
