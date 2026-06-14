import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../../config.dart';
import '../../providers/events_provider.dart';
import '../../providers/practice_provider.dart';
import '../../models/event_model.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'practice_dashboard.dart';
import 'events_list_screen.dart';
import 'pdf_viewer_screen.dart';

class ArenaHomeScreen extends StatefulWidget {
  const ArenaHomeScreen({Key? key}) : super(key: key);

  @override
  State<ArenaHomeScreen> createState() => _ArenaHomeScreenState();
}

class _ArenaHomeScreenState extends State<ArenaHomeScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<EventsProvider>(context, listen: false).fetchTalentCandidates();
      Provider.of<PracticeProvider>(context, listen: false).fetchMaterials();
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header
          const SizedBox(height: 10),
          Center(
            child: Text(
              'The Arena',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 32,
                fontWeight: FontWeight.w800,
                color: AppConfig.primaryColor,
                letterSpacing: -0.5,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Center(
            child: Text(
              'Choose your battleground and prove your skills.',
              style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted, fontSize: 14, fontWeight: FontWeight.w500),
            ),
          ),
          const SizedBox(height: 32),

          // Modes List using Tactile Cards
          _buildModeCard(
            context: context,
            iconData: Icons.track_changes_rounded,
            title: 'Solo Practice',
            description: 'Hone your skills against the clock. Earn XP and coins at your own pace.',
            buttonText: 'Enter Arena',
            isDark: isDark,
            gradient: const LinearGradient(
              colors: [Color(0xFFE0E0FF), Color(0xFFE6E8EE)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            darkGradient: LinearGradient(
              colors: [const Color(0xFF4B53BB).withOpacity(0.15), const Color(0xFF6351A2).withOpacity(0.15)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const PracticeDashboardScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 20),

          _buildModeCard(
            context: context,
            iconData: Icons.event_available_rounded,
            title: 'Special Events',
            description: 'Join live aptitude challenges hosted by top recruiters. Prove your mettle.',
            buttonText: 'Explore Events',
            isDark: isDark,
            badgeText: 'NEW',
            badgeColor: AppConfig.dangerColor,
            gradient: const LinearGradient(
              colors: [Color(0xFFFFDAD6), Color(0xFFE0E0FF)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            darkGradient: LinearGradient(
              colors: [AppConfig.dangerColor.withOpacity(0.15), const Color(0xFF4B53BB).withOpacity(0.15)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const EventsListScreen(),
                ),
              );
            },
          ),
          const SizedBox(height: 32),

          // Leaderboard Section Header
          Row(
            children: [
              const Icon(Icons.emoji_events_rounded, color: Colors.amber, size: 24),
              const SizedBox(width: 8),
              Text(
                'Global Leaderboard',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Leaderboard Card
          Consumer<EventsProvider>(
            builder: (context, eventsProvider, child) {
              if (eventsProvider.isLoading && eventsProvider.candidatesList.isEmpty) {
                return const TactileCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                );
              }

              final candidates = List<CandidateInfoModel>.from(eventsProvider.candidatesList);
              // Sort by level desc, then exp desc
              candidates.sort((a, b) {
                if (b.level != a.level) {
                  return b.level.compareTo(a.level);
                }
                return b.exp.compareTo(a.exp);
              });

              if (candidates.isEmpty) {
                return TactileCard(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No players found on the leaderboard.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppConfig.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return TactileCard(
                padding: const EdgeInsets.all(12),
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: candidates.length,
                  separatorBuilder: (context, index) => Divider(
                    color: isDark ? Colors.white12 : Colors.black12,
                    height: 1,
                  ),
                  itemBuilder: (context, index) {
                    final candidate = candidates[index];
                    final rank = index + 1;

                    Widget rankWidget;
                    if (rank == 1) {
                      rankWidget = const Icon(Icons.emoji_events, color: Color(0xFFFFD700), size: 22);
                    } else if (rank == 2) {
                      rankWidget = const Icon(Icons.emoji_events, color: Color(0xFFC0C0C0), size: 22);
                    } else if (rank == 3) {
                      rankWidget = const Icon(Icons.emoji_events, color: Color(0xFFCD7F32), size: 22);
                    } else {
                      rankWidget = Container(
                        width: 28,
                        height: 28,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: isDark ? Colors.white.withOpacity(0.05) : Colors.black.withOpacity(0.03),
                        ),
                        alignment: Alignment.center,
                        child: Text(
                          '#$rank',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppConfig.textMuted,
                          ),
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
                      child: Row(
                        children: [
                          rankWidget,
                          const SizedBox(width: 14),
                          CircleAvatar(
                            radius: 18,
                            backgroundColor: AppConfig.primaryColor.withOpacity(0.15),
                            child: Text(
                              candidate.username.isNotEmpty ? candidate.username[0].toUpperCase() : '?',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                color: AppConfig.primaryColor,
                                fontSize: 14,
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                candidate.hasNameColor
                                    ? ShaderMask(
                                        shaderCallback: (bounds) => AppConfig.primaryGradient.createShader(
                                          Rect.fromLTWH(0, 0, bounds.width, bounds.height),
                                        ),
                                        child: Text(
                                          candidate.username,
                                          style: GoogleFonts.plusJakartaSans(
                                            fontSize: 15,
                                            fontWeight: FontWeight.bold,
                                            color: Colors.white,
                                          ),
                                        ),
                                      )
                                    : Text(
                                        candidate.username,
                                        style: GoogleFonts.plusJakartaSans(
                                          fontSize: 15,
                                          fontWeight: FontWeight.bold,
                                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                                        ),
                                      ),
                                if (candidate.organization.isNotEmpty) ...[
                                  const SizedBox(height: 2),
                                  Text(
                                    candidate.organization,
                                    style: GoogleFonts.plusJakartaSans(
                                      fontSize: 11,
                                      color: AppConfig.textMuted,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: AppConfig.primaryColor.withOpacity(0.1),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              'Lvl ${candidate.level}',
                              style: GoogleFonts.plusJakartaSans(
                                color: AppConfig.primaryColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${candidate.exp} XP',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: isDark ? AppConfig.textLight : AppConfig.textDark,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
          
          const SizedBox(height: 32),

          // Study Materials Section Header
          Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: AppConfig.primaryColor, size: 24),
              const SizedBox(width: 8),
              Text(
                'Study Materials',
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: isDark ? AppConfig.textLight : AppConfig.textDark,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Study Materials List
          Consumer<PracticeProvider>(
            builder: (context, practice, child) {
              if (practice.isLoading && practice.materials.isEmpty) {
                return const TactileCard(
                  child: Center(
                    child: Padding(
                      padding: EdgeInsets.all(24.0),
                      child: CircularProgressIndicator(color: AppConfig.primaryColor),
                    ),
                  ),
                );
              }

              if (practice.materials.isEmpty) {
                return TactileCard(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 24),
                    child: Center(
                      child: Text(
                        'No study materials uploaded yet.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppConfig.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                );
              }

              return Column(
                children: practice.materials.map((material) {
                  return TactileCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(4),
                    radius: 20,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.picture_as_pdf, color: Colors.redAccent, size: 24),
                      ),
                      title: Text(
                        material['name'] ?? '',
                        style: GoogleFonts.plusJakartaSans(
                          fontWeight: FontWeight.bold,
                          fontSize: 14,
                          color: isDark ? AppConfig.textLight : AppConfig.textDark,
                        ),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          'Size: ${material['size'] ?? "Unknown"}',
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: 11,
                            color: AppConfig.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      trailing: Icon(Icons.open_in_new, size: 18, color: isDark ? AppConfig.textLight : AppConfig.textDark),
                      onTap: () {
                        final filename = material['filename'] ?? '';
                        final title = material['name'] ?? '';
                        final materialUrl = '${AppConfig.baseUrl}/tests/arena/practice/pdf/${Uri.encodeComponent(filename)}';
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => PDFViewerScreen(
                              url: materialUrl,
                              filename: filename,
                              title: title,
                            ),
                          ),
                        );
                      },
                    ),
                  );
                }).toList(),
              );
            },
          ),
          
          const SizedBox(height: 100), // Safe bottom spacing
        ],
      ),
    );
  }

  Widget _buildModeCard({
    required BuildContext context,
    required IconData iconData,
    required String title,
    required String description,
    required String buttonText,
    required bool isDark,
    required Gradient gradient,
    required Gradient darkGradient,
    required VoidCallback onPressed,
    String? badgeText,
    Color? badgeColor,
    bool isDisabled = false,
  }) {
    return TactileCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Visual Top Section
          Container(
            height: 110,
            decoration: BoxDecoration(
              gradient: isDark ? darkGradient : gradient,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            ),
            child: Stack(
              children: [
                Center(
                  child: Icon(
                    iconData,
                    size: 50,
                    color: isDark ? Colors.white : AppConfig.primaryColor,
                  ),
                ),
                if (badgeText != null)
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: isDisabled ? Colors.grey[600] : badgeColor,
                        borderRadius: BorderRadius.circular(50),
                      ),
                      child: Text(
                        badgeText,
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Content Bottom Section
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Text(
                  title,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  description,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 12,
                    color: AppConfig.textMuted,
                    height: 1.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 18),
                TactileButton(
                  text: buttonText,
                  onPressed: isDisabled ? null : onPressed,
                  isPrimary: !isDisabled,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
