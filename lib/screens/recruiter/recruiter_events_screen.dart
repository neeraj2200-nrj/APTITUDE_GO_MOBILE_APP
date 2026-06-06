import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/events_provider.dart';
import '../../widgets/gradient_button.dart';

class RecruiterEventsTab extends StatefulWidget {
  const RecruiterEventsTab({Key? key}) : super(key: key);

  @override
  State<RecruiterEventsTab> createState() => _RecruiterEventsTabState();
}

class _RecruiterEventsTabState extends State<RecruiterEventsTab> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _limitController = TextEditingController(text: '10');
  final _durationController = TextEditingController(text: '600');
  final _thresholdController = TextEditingController(text: '0');
  
  String _thresholdType = 'TIME';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EventsProvider>(context, listen: false).fetchRecruiterEvents();
    });
  }

  void _showLeaderboard(int eventId, String title) async {
    final provider = Provider.of<EventsProvider>(context, listen: false);
    final results = await provider.fetchEventLeaderboard(eventId);
    if (!mounted) return;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$title - Leaderboard', style: const TextStyle(fontFamily: 'Outfit')),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: results.isEmpty
              ? const Center(child: Text('No submissions yet.'))
              : ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final entry = results[index];
                    return ListTile(
                      leading: CircleAvatar(
                        child: Text('${index + 1}'),
                      ),
                      title: Text(entry.username),
                      subtitle: Text('LVL ${entry.level} | ${entry.email}'),
                      trailing: Text(
                        '${entry.score ?? 0} Marks',
                        style: const TextStyle(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
        ],
      ),
    );
  }

  void _cancelEvent(int eventId) async {
    final provider = Provider.of<EventsProvider>(context, listen: false);
    final success = await provider.cancelEvent(eventId);
    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Event cancelled successfully.')),
      );
    }
  }

  void _openCreateEventSheet() {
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
              const Text(
                'Create Timed Assessment',
                style: TextStyle(fontFamily: 'Outfit', fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: 'Event Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _limitController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Total Questions'),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: TextField(
                      controller: _durationController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Duration (Seconds)'),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              
              DropdownButtonFormField<String>(
                value: _thresholdType,
                decoration: const InputDecoration(labelText: 'Eligibility Type'),
                items: const [
                  DropdownMenuItem(value: 'TIME', child: Text('FCFS Limit (Participants count)')),
                  DropdownMenuItem(value: 'LEVEL', child: Text('Level Restriction (Min user level)')),
                ],
                onChanged: (val) {
                  if (val != null) setState(() => _thresholdType = val);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _thresholdController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Eligibility Value'),
              ),
              const SizedBox(height: 32),
              
              GradientButton(
                text: 'Create & Add Questions',
                onPressed: _submitCreateEvent,
              ),
              const SizedBox(height: 20),
            ],
          ),
        ),
      ),
    );
  }

  void _submitCreateEvent() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final provider = Provider.of<EventsProvider>(context, listen: false);
    
    // We will simulate start/end times: start now, end in 2 days
    final now = DateTime.now();
    final end = now.add(const Duration(days: 2));

    final eventId = await provider.createEvent({
      'title': title,
      'description': _descController.text.trim(),
      'start_time': now.toIsoformatString(),
      'end_time': end.toIsoformatString(),
      'total_questions': int.tryParse(_limitController.text) ?? 10,
      'time_limit_seconds': int.tryParse(_durationController.text) ?? 600,
      'threshold_type': _thresholdType,
      'threshold_value': int.tryParse(_thresholdController.text) ?? 0,
    });

    if (mounted) {
      Navigator.pop(context); // Close sheet
      
      if (eventId != null) {
        _titleController.clear();
        _descController.clear();
        _showAddQuestionsDialog(eventId);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(provider.errorMessage ?? 'Failed to create event.')),
        );
      }
    }
  }

  void _showAddQuestionsDialog(int eventId) {
    final qTextController = TextEditingController();
    final optAController = TextEditingController();
    final optBController = TextEditingController();
    final optCController = TextEditingController();
    final optDController = TextEditingController();
    
    String correctOpt = 'A';

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Add Event Question', style: TextStyle(fontFamily: 'Outfit')),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(controller: qTextController, decoration: const InputDecoration(labelText: 'Question Text')),
                TextField(controller: optAController, decoration: const InputDecoration(labelText: 'Option A')),
                TextField(controller: optBController, decoration: const InputDecoration(labelText: 'Option B')),
                TextField(controller: optCController, decoration: const InputDecoration(labelText: 'Option C')),
                TextField(controller: optDController, decoration: const InputDecoration(labelText: 'Option D')),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: correctOpt,
                  decoration: const InputDecoration(labelText: 'Correct Option'),
                  items: const [
                    DropdownMenuItem(value: 'A', child: Text('Option A')),
                    DropdownMenuItem(value: 'B', child: Text('Option B')),
                    DropdownMenuItem(value: 'C', child: Text('Option C')),
                    DropdownMenuItem(value: 'D', child: Text('Option D')),
                  ],
                  onChanged: (val) {
                    if (val != null) setDialogState(() => correctOpt = val);
                  },
                )
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Finish'),
            ),
            TextButton(
              onPressed: () async {
                final qText = qTextController.text.trim();
                if (qText.isNotEmpty) {
                  final provider = Provider.of<EventsProvider>(context, listen: false);
                  final ok = await provider.addEventQuestions(eventId, [
                    {
                      'text': qText,
                      'option_a': optAController.text.trim(),
                      'option_b': optBController.text.trim(),
                      'option_c': optCController.text.trim(),
                      'option_d': optDController.text.trim(),
                      'correct_option': correctOpt,
                      'marks': 1
                    }
                  ]);
                  if (ok) {
                    qTextController.clear();
                    optAController.clear();
                    optBController.clear();
                    optCController.clear();
                    optDController.clear();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Question added! Add more or tap Finish.')),
                    );
                  }
                }
              },
              child: const Text('Add Question'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      body: Consumer<EventsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.recruiterEvents.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Manage Assessments',
                      style: TextStyle(fontFamily: 'Outfit', fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    TextButton.icon(
                      onPressed: _openCreateEventSheet,
                      icon: const Icon(Icons.add),
                      label: const Text('New Event'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                Expanded(
                  child: provider.recruiterEvents.isEmpty
                      ? const Center(child: Text('No events created yet.', style: TextStyle(color: AppConfig.textMuted)))
                      : ListView.builder(
                          itemCount: provider.recruiterEvents.length,
                          itemBuilder: (context, index) {
                            final event = provider.recruiterEvents[index];
                            
                            return Container(
                              margin: const EdgeInsets.only(bottom: 12),
                              decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Expanded(
                                        child: Text(
                                          event.title,
                                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                        ),
                                      ),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: event.isLive ? Colors.green.withOpacity(0.2) : Colors.grey.withOpacity(0.2),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: Text(
                                          event.isLive ? 'ACTIVE' : 'INACTIVE',
                                          style: TextStyle(
                                            color: event.isLive ? Colors.green : Colors.grey,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Registrations: ${event.totalQuestions} Questions | limit: ${event.timeLimitSeconds ~/ 60} min',
                                    style: const TextStyle(fontSize: 12, color: AppConfig.textMuted),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.end,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => _showLeaderboard(event.id, event.title),
                                        icon: const Icon(Icons.leaderboard_outlined, size: 16),
                                        label: const Text('Leaderboard', style: TextStyle(fontSize: 12)),
                                      ),
                                      const SizedBox(width: 8),
                                      if (event.isLive)
                                        TextButton.icon(
                                          onPressed: () => _cancelEvent(event.id),
                                          icon: const Icon(Icons.cancel_outlined, size: 16, color: Colors.redAccent),
                                          label: const Text('Cancel', style: TextStyle(fontSize: 12, color: Colors.redAccent)),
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

// Simple extension helper for ISO datetime string representation
extension ISOString on DateTime {
  String toIsoformatString() {
    return toIso8601String();
  }
}
