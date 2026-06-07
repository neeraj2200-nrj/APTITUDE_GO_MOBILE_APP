import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/events_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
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

    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        title: Text(
          'Special Events',
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        iconTheme: IconThemeData(color: isDark ? AppConfig.textLight : AppConfig.textDark),
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: CustomPaint(
              painter: EtherealPainter(isDark: isDark),
            ),
          ),
          RefreshIndicator(
            onRefresh: () => Provider.of<EventsProvider>(context, listen: false).fetchCandidateEvents(),
            child: Consumer<EventsProvider>(
              builder: (context, provider, child) {
                if (provider.isLoading && provider.candidateEvents.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }

                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'Recruitment Events',
                        style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Participate in live hiring assessments hosted by companies directly.',
                        style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 20),
                      
                      Expanded(
                        child: provider.candidateEvents.isEmpty
                            ? Center(
                                child: Text(
                                  'No events active at the moment.',
                                  style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                                ),
                              )
                            : ListView.builder(
                                itemCount: provider.candidateEvents.length,
                                itemBuilder: (context, index) {
                                  final event = provider.candidateEvents[index];
                                  
                                  return TactileCard(
                                    margin: const EdgeInsets.only(bottom: 14),
                                    padding: const EdgeInsets.all(4),
                                    radius: 30,
                                    child: ListTile(
                                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                      title: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              event.title,
                                              style: GoogleFonts.plusJakartaSans(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 16,
                                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 8),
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
                                              style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Duration: ${event.timeLimitSeconds ~/ 60} mins | Questions: ${event.totalQuestions}',
                                              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Hosted by: ${event.recruiter}',
                                              style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
                                            ),
                                          ],
                                        ),
                                      ),
                                      trailing: Icon(Icons.arrow_forward_ios, size: 14, color: isDark ? AppConfig.textLight : AppConfig.textDark),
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
                );
              },
            ),
          ),
        ],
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
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.15),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color, width: 1),
      ),
      child: Text(
        text,
        style: GoogleFonts.plusJakartaSans(color: color, fontSize: 9, fontWeight: FontWeight.bold),
      ),
    );
  }
}
