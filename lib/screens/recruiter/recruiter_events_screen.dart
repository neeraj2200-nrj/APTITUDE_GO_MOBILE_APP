import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/events_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';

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

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _limitController.dispose();
    _durationController.dispose();
    _thresholdController.dispose();
    super.dispose();
  }

  void _showLeaderboard(int eventId, String title) async {
    final provider = Provider.of<EventsProvider>(context, listen: false);
    final results = await provider.fetchEventLeaderboard(eventId);
    if (!mounted) return;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
        title: Text(
          '$title - Leaderboard', 
          style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
        ),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: results.isEmpty
              ? Center(
                  child: Text(
                    'No submissions yet.',
                    style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                  ),
                )
              : ListView.builder(
                  itemCount: results.length,
                  itemBuilder: (context, index) {
                    final entry = results[index];
                    return TactileCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      radius: 14,
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: AppConfig.primaryColor.withOpacity(0.15),
                            child: Text(
                              '${index + 1}',
                              style: GoogleFonts.plusJakartaSans(color: AppConfig.primaryColor, fontWeight: FontWeight.bold),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  entry.username,
                                  style: GoogleFonts.plusJakartaSans(
                                    fontWeight: FontWeight.bold,
                                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                  ),
                                ),
                                Text(
                                  'LVL ${entry.level} | ${entry.email}',
                                  style: GoogleFonts.plusJakartaSans(fontSize: 10, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            '${entry.score ?? 0} Marks',
                            style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Close', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textMuted)),
          ),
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
                    'Create Timed Assessment',
                    style: GoogleFonts.plusJakartaSans(fontSize: 20, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                  ),
                  const SizedBox(height: 20),
                  
                  TactileInput(
                    labelText: 'Event Title',
                    hintText: 'e.g. Summer Coding Sprint',
                    controller: _titleController,
                  ),
                  const SizedBox(height: 16),
                  
                  TactileInput(
                    labelText: 'Description',
                    hintText: 'Rules and requirements...',
                    controller: _descController,
                    maxLines: 3,
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(
                        child: TactileInput(
                          labelText: 'Total Questions',
                          hintText: '10',
                          controller: _limitController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: TactileInput(
                          labelText: 'Duration (Seconds)',
                          hintText: '600',
                          controller: _durationController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  Padding(
                    padding: const EdgeInsets.only(left: 10.0, bottom: 6.0),
                    child: Text(
                      'Eligibility Type',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppConfig.primaryColor,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                  Container(
                    decoration: AppConfig.neumorphicRecessedDecoration(isDark: isDark, radius: 9999),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: DropdownButtonFormField<String>(
                      value: _thresholdType,
                      decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero),
                      dropdownColor: isDark ? AppConfig.bgDark : Colors.white,
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 14,
                        color: isDark ? AppConfig.textLight : AppConfig.textDark,
                      ),
                      items: const [
                        DropdownMenuItem(value: 'TIME', child: Text('FCFS Limit (Participants count)')),
                        DropdownMenuItem(value: 'LEVEL', child: Text('Level Restriction (Min user level)')),
                      ],
                      onChanged: (val) {
                        if (val != null) setState(() => _thresholdType = val);
                      },
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  TactileInput(
                    labelText: 'Eligibility Value',
                    hintText: '0',
                    controller: _thresholdController,
                    keyboardType: TextInputType.number,
                  ),
                  const SizedBox(height: 28),
                  
                  TactileButton(
                    text: 'Create & Add Questions',
                    onPressed: _submitCreateEvent,
                    icon: Icons.add_circle_outline,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  void _submitCreateEvent() async {
    final title = _titleController.text.trim();
    if (title.isEmpty) return;

    final provider = Provider.of<EventsProvider>(context, listen: false);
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
        builder: (context, setDialogState) {
          final isDark = Theme.of(context).brightness == Brightness.dark;
          return AlertDialog(
            backgroundColor: isDark ? AppConfig.bgDark : Colors.white,
            title: Text(
              'Add Event Question', 
              style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
            ),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TactileInput(labelText: 'Question Text', hintText: 'Enter question text...', controller: qTextController),
                const SizedBox(height: 10),
                TactileInput(labelText: 'Option A', hintText: 'Option A value', controller: optAController),
                const SizedBox(height: 10),
                TactileInput(labelText: 'Option B', hintText: 'Option B value', controller: optBController),
                const SizedBox(height: 10),
                TactileInput(labelText: 'Option C', hintText: 'Option C value', controller: optCController),
                const SizedBox(height: 10),
                TactileInput(labelText: 'Option D', hintText: 'Option D value', controller: optDController),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.only(left: 8.0, bottom: 4.0),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      'Correct Option',
                      style: GoogleFonts.plusJakartaSans(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppConfig.primaryColor,
                      ),
                    ),
                  ),
                ),
                Container(
                  decoration: AppConfig.neumorphicRecessedDecoration(radius: 9999),
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: DropdownButtonFormField<String>(
                    value: correctOpt,
                    decoration: const InputDecoration(border: InputBorder.none, contentPadding: EdgeInsets.zero),
                    items: const [
                      DropdownMenuItem(value: 'A', child: Text('Option A')),
                      DropdownMenuItem(value: 'B', child: Text('Option B')),
                      DropdownMenuItem(value: 'C', child: Text('Option C')),
                      DropdownMenuItem(value: 'D', child: Text('Option D')),
                    ],
                    onChanged: (val) {
                      if (val != null) setDialogState(() => correctOpt = val);
                    },
                  ),
                )
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                qTextController.dispose();
                optAController.dispose();
                optBController.dispose();
                optCController.dispose();
                optDController.dispose();
                Navigator.pop(context);
              },
              child: Text('Finish', style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.textMuted)),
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
              child: Text(
                'Add Question', 
                style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
              ),
            ),
          ],
        );
      },
    ),
  );
}

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: Colors.transparent, // transparency so background paints show
      body: Consumer<EventsProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading && provider.recruiterEvents.isEmpty) {
            return const Center(child: CircularProgressIndicator());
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
                        'Manage Assessments',
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.plusJakartaSans(fontSize: 18, fontWeight: FontWeight.bold, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                      ),
                    ),
                    const SizedBox(width: 8),
                    TextButton.icon(
                      onPressed: _openCreateEventSheet,
                      icon: const Icon(Icons.add, color: AppConfig.primaryColor),
                      label: Text(
                        'New Event', 
                        style: GoogleFonts.plusJakartaSans(fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                
                Expanded(
                  child: provider.recruiterEvents.isEmpty
                      ? Center(
                          child: Text(
                            'No events created yet.', 
                            style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontWeight: FontWeight.bold),
                          ),
                        )
                      : ListView.builder(
                          itemCount: provider.recruiterEvents.length,
                          padding: const EdgeInsets.only(bottom: 100),
                          itemBuilder: (context, index) {
                            final event = provider.recruiterEvents[index];
                            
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
                                          event.title,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontWeight: FontWeight.bold, 
                                            fontSize: 16,
                                            color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: event.isLive 
                                              ? Colors.green.withOpacity(0.15) 
                                              : Colors.grey.withOpacity(0.15),
                                          borderRadius: BorderRadius.circular(8),
                                          border: Border.all(
                                            color: event.isLive ? Colors.green : Colors.grey,
                                            width: 1,
                                          ),
                                        ),
                                        child: Text(
                                          event.isLive ? 'ACTIVE' : 'INACTIVE',
                                          style: GoogleFonts.plusJakartaSans(
                                            color: event.isLive ? Colors.green : Colors.grey,
                                            fontSize: 9,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      )
                                    ],
                                  ),
                                  const SizedBox(height: 8),
                                  Text(
                                    'Questions: ${event.totalQuestions} | Duration: ${event.timeLimitSeconds ~/ 60} mins',
                                    style: GoogleFonts.plusJakartaSans(fontSize: 12, color: AppConfig.textMuted, fontWeight: FontWeight.w500),
                                  ),
                                  const SizedBox(height: 12),
                                  Wrap(
                                    alignment: WrapAlignment.end,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    spacing: 12,
                                    runSpacing: 4,
                                    children: [
                                      TextButton.icon(
                                        onPressed: () => _showLeaderboard(event.id, event.title),
                                        icon: const Icon(Icons.leaderboard_outlined, size: 16, color: AppConfig.primaryColor),
                                        label: Text(
                                          'Leaderboard', 
                                          style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: AppConfig.primaryColor),
                                        ),
                                      ),
                                      if (event.isLive)
                                        TextButton.icon(
                                          onPressed: () => _cancelEvent(event.id),
                                          icon: const Icon(Icons.cancel_outlined, size: 16, color: Colors.redAccent),
                                          label: Text(
                                            'Cancel', 
                                            style: GoogleFonts.plusJakartaSans(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.redAccent),
                                          ),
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

extension ISOString on DateTime {
  String toIsoformatString() {
    return toIso8601String();
  }
}
