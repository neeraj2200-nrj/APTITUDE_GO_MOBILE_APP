import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../config.dart';
import '../../providers/practice_provider.dart';

class PracticePdfsTab extends StatefulWidget {
  const PracticePdfsTab({Key? key}) : super(key: key);

  @override
  State<PracticePdfsTab> createState() => _PracticePdfsTabState();
}

class _PracticePdfsTabState extends State<PracticePdfsTab> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<PracticeProvider>(context, listen: false).fetchPdfs();
    });
  }

  void _openPdf(String name) async {
    // Connect to Django's watermarked PDF view
    // Django URL format: /tests/arena/practice/pdf/<filename>
    final baseWithoutApi = AppConfig.baseUrl; // e.g. http://10.0.2.2:8000
    final pdfUrl = '$baseWithoutApi/tests/arena/practice/pdf/$name';
    
    final uri = Uri.parse(pdfUrl);
    try {
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Could not open PDF viewer. Link may be unavailable.')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error launching PDF: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return RefreshIndicator(
      onRefresh: () => Provider.of<PracticeProvider>(context, listen: false).fetchPdfs(),
      child: Consumer<PracticeProvider>(
        builder: (context, practice, child) {
          if (practice.isLoading && practice.pdfs.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }

          return SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Info header card
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: AppConfig.glassmorphicBox(isDark: isDark),
                  child: const Row(
                    children: [
                      Text('📚', style: TextStyle(fontSize: 40)),
                      SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Practice Materials',
                              style: TextStyle(fontFamily: 'Outfit', fontWeight: FontWeight.bold, fontSize: 18),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Download resources dynamically watermarked with your account details.',
                              style: TextStyle(fontSize: 12, color: AppConfig.textMuted),
                            ),
                          ],
                        ),
                      )
                    ],
                  ),
                ),
                
                const SizedBox(height: 24),
                
                if (practice.pdfs.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(32),
                    decoration: AppConfig.glassmorphicBox(isDark: isDark),
                    child: const Center(
                      child: Text(
                        'No PDF materials uploaded yet on the server.',
                        style: TextStyle(color: AppConfig.textMuted),
                      ),
                    ),
                  )
                else
                  ...practice.pdfs.map((pdf) => Container(
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: AppConfig.glassmorphicBox(isDark: isDark, radius: 14),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.redAccent.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(Icons.picture_as_pdf, color: Colors.redAccent),
                      ),
                      title: Text(
                        pdf['name'] ?? '',
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          'Size: ${pdf['size'] ?? "Unknown"}',
                          style: const TextStyle(fontSize: 11, color: AppConfig.textMuted),
                        ),
                      ),
                      trailing: const Icon(Icons.open_in_new, size: 18),
                      onTap: () => _openPdf(pdf['name']),
                    ),
                  )).toList(),
                
                const SizedBox(height: 40),
              ],
            ),
          );
        },
      ),
    );
  }
}
