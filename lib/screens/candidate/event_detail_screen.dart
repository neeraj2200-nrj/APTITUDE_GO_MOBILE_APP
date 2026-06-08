import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../models/event_model.dart';
import '../../providers/events_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'event_test_screen.dart';

class EventDetailScreen extends StatefulWidget {
  final EventModel event;

  const EventDetailScreen({Key? key, required this.event}) : super(key: key);

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  late EventModel _event;

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  void _register() async {
    final provider = Provider.of<EventsProvider>(context, listen: false);
    final success = await provider.registerForEvent(_event.id);
    if (mounted) {
      if (success) {
        setState(() {
          _event = provider.candidateEvents.firstWhere((e) => e.id == _event.id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Successfully registered for event!')),
        );
      } else {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            backgroundColor: AppConfig.surfaceContainer,
            title: Text(
              'Registration Denied',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textDark),
            ),
            content: Text(
              provider.errorMessage ?? 'You do not meet the requirements.',
              style: GoogleFonts.plusJakartaSans(color: AppConfig.textDark),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text('OK', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor)),
              ),
            ],
          ),
        );
      }
    }
  }

  void _startTest() async {
    final provider = Provider.of<EventsProvider>(context, listen: false);
    final success = await provider.startEventTest(_event.id);
    if (mounted) {
      if (success) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => EventTestScreen(eventId: _event.id, title: _event.title),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.errorMessage ?? 'Failed to start event test.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    
    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        title: Text(
          'Event Details',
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
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  GlassCard(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _event.title,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Hosted by ${_event.recruiter}',
                          style: GoogleFonts.plusJakartaSans(fontSize: 13, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 16),
                        const Divider(color: Colors.white24),
                        const SizedBox(height: 16),
                        _buildInfoRow(Icons.category_outlined, 'Assessment Category', _event.category, isDark),
                        const SizedBox(height: 16),
                        _buildInfoRow(Icons.timer_outlined, 'Duration Limit', '${_event.timeLimitSeconds ~/ 60} Minutes', isDark),
                        const SizedBox(height: 16),
                        _buildInfoRow(Icons.help_outline_outlined, 'Total Questions', '${_event.totalQuestions} Questions', isDark),
                        const SizedBox(height: 16),
                        _buildInfoRow(
                          Icons.lock_clock_outlined, 
                          'Threshold Restrictions', 
                          _event.thresholdType == 'LEVEL' 
                              ? 'Requires Candidate Level ${_event.thresholdValue}' 
                              : 'First Come First Serve (Max ${_event.thresholdValue} candidates)',
                          isDark
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  
                  // Description Card
                  GlassCard(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Assessment Information',
                          style: GoogleFonts.plusJakartaSans(
                            fontWeight: FontWeight.bold,
                            fontSize: 16,
                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _event.description.isNotEmpty ? _event.description : 'No description provided by the recruiter.',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 13, 
                            height: 1.5,
                            color: isDark ? Colors.white70 : Colors.black87,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 36),
                  
                  // Status & Action button
                  _buildActionButton(isDark),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String val, bool isDark) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: AppConfig.primaryColor.withOpacity(0.1),
            shape: BoxShape.circle,
          ),
          child: Icon(icon, color: AppConfig.primaryColor, size: 20),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: GoogleFonts.plusJakartaSans(fontSize: 11, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
              ),
              const SizedBox(height: 2),
              Text(
                val,
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold, 
                  fontSize: 13,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
            ],
          ),
        )
      ],
    );
  }

  Widget _buildActionButton(bool isDark) {
    if (_event.completed) {
      return Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? const Color(0x26FFFFFF) : Colors.black.withOpacity(0.05),
          borderRadius: BorderRadius.circular(9999),
          border: Border.all(color: isDark ? Colors.white12 : Colors.black12, width: 1.5),
        ),
        child: Center(
          child: Text(
            'Test Completed! Score: ${_event.score ?? 0} marks',
            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: Colors.grey, fontSize: 15),
          ),
        ),
      );
    }

    if (_event.isLive) {
      if (_event.registered) {
        return TactileButton(
          text: 'Start Assessment Test',
          onPressed: _startTest,
          icon: Icons.play_arrow,
        );
      } else {
        return TactileButton(
          text: 'Register & Take Test Now',
          onPressed: _register,
          icon: Icons.person_add,
        );
      }
    } else {
      // Upcoming or Past
      if (_event.registered) {
        return Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppConfig.primaryColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(9999),
            border: Border.all(color: AppConfig.primaryColor, width: 1.5),
          ),
          child: Center(
            child: Text(
              'Registered! Wait for live window to open.',
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor, fontSize: 15),
            ),
          ),
        );
      } else {
        return TactileButton(
          text: 'Register For Event',
          onPressed: _register,
          icon: Icons.add_circle_outline,
        );
      }
    }
  }
}
