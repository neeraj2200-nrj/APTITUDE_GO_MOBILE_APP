import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../models/event_model.dart';
import '../../providers/events_provider.dart';
import '../../widgets/gradient_button.dart';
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
          // Re-fetch event from the refreshed list
          _event = provider.candidateEvents.firstWhere((e) => e.id == _event.id);
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Successfully registered for event!')),
        );
      } else {
        showDialog(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Registration Denied', style: TextStyle(fontFamily: 'Outfit')),
            content: Text(provider.errorMessage ?? 'You do not meet the requirements.'),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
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
      appBar: AppBar(
        title: const Text('Event Details', style: TextStyle(fontFamily: 'Outfit')),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                padding: const EdgeInsets.all(24),
                decoration: AppConfig.glassmorphicBox(isDark: isDark),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _event.title,
                      style: const TextStyle(fontFamily: 'Outfit', fontSize: 24, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Hosted by ${_event.recruiter}',
                      style: const TextStyle(fontSize: 13, color: AppConfig.textMuted),
                    ),
                    const SizedBox(height: 16),
                    const Divider(),
                    const SizedBox(height: 16),
                    _buildInfoRow(Icons.category, 'Assessment Category', _event.category),
                    const SizedBox(height: 12),
                    _buildInfoRow(Icons.timer, 'Duration Limit', '${_event.timeLimitSeconds ~/ 60} Minutes'),
                    const SizedBox(height: 12),
                    _buildInfoRow(Icons.help_outline, 'Total Questions', '${_event.totalQuestions} Questions'),
                    const SizedBox(height: 12),
                    _buildInfoRow(
                      Icons.lock_clock, 
                      'Threshold Restrictions', 
                      _event.thresholdType == 'LEVEL' 
                          ? 'Requires Candidate Level ${_event.thresholdValue}' 
                          : 'First Come First Serve (Max ${_event.thresholdValue} candidates)'
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              
              // Description Card
              Container(
                padding: const EdgeInsets.all(20),
                decoration: AppConfig.glassmorphicBox(isDark: isDark),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Assessment Information',
                      style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _event.description.isNotEmpty ? _event.description : 'No description provided by the recruiter.',
                      style: const TextStyle(fontSize: 13, height: 1.5),
                    ),
                  ],
                ),
              ),
              
              const SizedBox(height: 40),
              
              // Status & Action button
              _buildActionButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String title, String val) {
    return Row(
      children: [
        Icon(icon, color: AppConfig.primaryColor, size: 20),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontSize: 11, color: AppConfig.textMuted)),
            Text(val, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
          ],
        )
      ],
    );
  }

  Widget _buildActionButton() {
    if (_event.completed) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.grey.withOpacity(0.2),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            'Test Completed! Score: ${_event.score ?? 0} marks',
            style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.grey),
          ),
        ),
      );
    }

    if (_event.isLive) {
      if (_event.registered) {
        return GradientButton(
          text: 'Start Assessment Test',
          onPressed: _startTest,
        );
      } else {
        return GradientButton(
          text: 'Register & Take Test Now',
          onPressed: _register,
        );
      }
    } else {
      // Upcoming or Past
      if (_event.registered) {
        return Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppConfig.primaryColor.withOpacity(0.2),
            borderRadius: BorderRadius.circular(12),
          ),
          child: const Center(
            child: Text(
              'Registered! Wait for live window to open.',
              style: TextStyle(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
            ),
          ),
        );
      } else {
        return GradientButton(
          text: 'Register For Event',
          onPressed: _register,
        );
      }
    }
  }
}
