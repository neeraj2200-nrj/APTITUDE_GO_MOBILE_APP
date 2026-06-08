import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../providers/practice_provider.dart';
import '../../widgets/tactile_glass_widgets.dart';
import 'pdf_viewer_screen.dart';

class PracticeMaterialsTab extends StatefulWidget {
  const PracticeMaterialsTab({Key? key}) : super(key: key);

  @override
  State<PracticeMaterialsTab> createState() => _PracticeMaterialsTabState();
}

class _PracticeMaterialsTabState extends State<PracticeMaterialsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PracticeProvider>(context, listen: false).fetchMaterials();
    });
  }

  void _openMaterial(String filename, String title) {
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
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<PracticeProvider>(context, listen: false).fetchMaterials(),
      child: Consumer<PracticeProvider>(
        builder: (context, practice, child) {
          if (practice.isLoading && practice.materials.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(40.0),
                child: CircularProgressIndicator(),
              ),
            );
          }

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info header card (Glass Card / Neumorphic Card)
                GlassCard(
                  padding: const EdgeInsets.all(20),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppConfig.primaryColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.menu_book_rounded, color: AppConfig.primaryColor, size: 32),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Study Materials',
                              style: GoogleFonts.plusJakartaSans(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: isDark ? AppConfig.textLight : AppConfig.textDark,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              'Download resources dynamically watermarked with your account details.',
                              style: GoogleFonts.plusJakartaSans(
                                fontSize: 12,
                                color: AppConfig.textMuted,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                if (practice.materials.isEmpty)
                  GlassCard(
                    padding: const EdgeInsets.all(32),
                    child: Center(
                      child: Text(
                        'No study materials uploaded yet on the server.',
                        style: GoogleFonts.plusJakartaSans(
                          color: AppConfig.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  )
                else
                  ...practice.materials.map((material) => TactileCard(
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(4),
                    radius: 30,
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
                      onTap: () => _openMaterial(material['filename'] ?? '', material['name'] ?? ''),
                    ),
                  )).toList(),
                
                const SizedBox(height: 80),
              ],
            ),
          );
        },
      ),
    );
  }
}
