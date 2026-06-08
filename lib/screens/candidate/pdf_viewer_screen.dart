import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:path_provider/path_provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../config.dart';
import '../../services/api_service.dart';
import '../../widgets/tactile_glass_widgets.dart';

class PDFViewerScreen extends StatefulWidget {
  final String url;
  final String filename;
  final String title;
  final String? localPath;

  const PDFViewerScreen({
    Key? key,
    required this.url,
    required this.filename,
    required this.title,
    this.localPath,
  }) : super(key: key);

  @override
  State<PDFViewerScreen> createState() => _PDFViewerScreenState();
}

class _PDFViewerScreenState extends State<PDFViewerScreen> {
  String? _localFilePath;
  bool _isLoading = true;
  String? _errorMessage;
  int _totalPages = 0;
  int _currentPage = 0;
  bool _pdfReady = false;
  PDFViewController? _pdfViewController;

  @override
  void initState() {
    super.initState();
    _downloadAndSavePdf();
  }

  Future<void> _downloadAndSavePdf() async {
    if (widget.localPath != null) {
      if (mounted) {
        setState(() {
          _localFilePath = widget.localPath;
          _isLoading = false;
        });
      }
      return;
    }
    try {
      // 1. Try to load from local assets first for offline/standalone execution
      try {
        final String assetPath = 'assets/materials/${widget.filename}';
        final ByteData data = await rootBundle.load(assetPath);
        final Uint8List bytes = data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
        final dir = await getTemporaryDirectory();
        
        final String safeName = widget.title.replaceAll(RegExp(r'[^\w\s\-\.]'), '_') + '.pdf';
        final file = File('${dir.path}/$safeName');
        await file.writeAsBytes(bytes);

        if (mounted) {
          setState(() {
            _localFilePath = file.path;
            _isLoading = false;
          });
        }
        return; // Loading successful, bypass server download
      } catch (assetError) {
        debugPrint('Asset load failed: $assetError. Falling back to HTTP download.');
      }

      // 2. HTTP Fallback download
      final apiService = ApiService();
      final response = await apiService.get(widget.url);

      if (response.statusCode == 200) {
        final Uint8List bytes = response.bodyBytes;
        final dir = await getTemporaryDirectory();
        
        final String safeName = widget.title.replaceAll(RegExp(r'[^\w\s\-\.]'), '_') + '.pdf';
        final file = File('${dir.path}/$safeName');
        await file.writeAsBytes(bytes);

        if (mounted) {
          setState(() {
            _localFilePath = file.path;
            _isLoading = false;
          });
        }
      } else {
        if (mounted) {
          setState(() {
            _errorMessage = 'Server error (${response.statusCode}): Could not fetch material.';
            _isLoading = false;
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Connection failed: Unable to open PDF viewer ($e)';
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
      appBar: AppBar(
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: isDark ? AppConfig.textLight : AppConfig.textDark),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          widget.title,
          style: GoogleFonts.plusJakartaSans(
            fontWeight: FontWeight.bold,
            color: isDark ? AppConfig.textLight : AppConfig.textDark,
          ),
        ),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          if (_pdfReady && _totalPages > 0)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: AppConfig.primaryColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${_currentPage + 1} / $_totalPages',
                    style: GoogleFonts.plusJakartaSans(
                      color: AppConfig.primaryColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SafeArea(
        child: _buildBody(isDark),
      ),
    );
  }

  Widget _buildBody(bool isDark) {
    if (_isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(
              'Downloading study material...',
              style: GoogleFonts.plusJakartaSans(
                color: AppConfig.textMuted,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      );
    }

    if (_errorMessage != null) {
      return Padding(
        padding: const EdgeInsets.all(24.0),
        child: Center(
          child: TactileCard(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.warning_amber_rounded, color: AppConfig.dangerColor, size: 48),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: GoogleFonts.plusJakartaSans(
                    fontWeight: FontWeight.bold,
                    color: isDark ? AppConfig.textLight : AppConfig.textDark,
                  ),
                ),
                const SizedBox(height: 24),
                TactileButton(
                  text: 'Retry',
                  onPressed: () {
                    setState(() {
                      _isLoading = true;
                      _errorMessage = null;
                    });
                    _downloadAndSavePdf();
                  },
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (_localFilePath == null) {
      return Center(
        child: Text(
          'Error opening PDF file.',
          style: GoogleFonts.plusJakartaSans(color: AppConfig.textMuted),
        ),
      );
    }

    return Stack(
      children: [
        PDFView(
          filePath: _localFilePath,
          enableSwipe: true,
          swipeHorizontal: false,
          autoSpacing: true,
          pageFling: true,
          pageSnap: true,
          backgroundColor: isDark ? AppConfig.bgDark : AppConfig.bgLight,
          onRender: (pages) {
            setState(() {
              _totalPages = pages ?? 0;
              _pdfReady = true;
            });
          },
          onError: (error) {
            setState(() {
              _errorMessage = error.toString();
            });
          },
          onPageError: (page, error) {
            setState(() {
              _errorMessage = 'Page $page error: $error';
            });
          },
          onViewCreated: (PDFViewController pdfViewController) {
            _pdfViewController = pdfViewController;
          },
          onPageChanged: (int? page, int? total) {
            setState(() {
              _currentPage = page ?? 0;
            });
          },
        ),
        if (!_pdfReady)
          const Center(
            child: CircularProgressIndicator(),
          ),
      ],
    );
  }
}
