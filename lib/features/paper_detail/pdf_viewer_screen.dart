import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class PdfViewerScreen extends StatefulWidget {
  const PdfViewerScreen({
    super.key,
    required this.title,
    required this.pdfUrl,
  });

  final String title;
  final String pdfUrl;

  /// Returns total bytes used by persistently cached offline PDFs.
  static Future<({int count, int bytes})> cacheStats() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/cached_pdfs');
    if (!await dir.exists()) return (count: 0, bytes: 0);
    var count = 0;
    var bytes = 0;
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.endsWith('.pdf')) {
        count++;
        bytes += await entity.length();
      }
    }
    return (count: count, bytes: bytes);
  }

  static Future<void> clearCache() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/cached_pdfs');
    if (await dir.exists()) {
      await dir.delete(recursive: true);
    }
  }

  @override
  State<PdfViewerScreen> createState() => _PdfViewerScreenState();
}

class _PdfViewerScreenState extends State<PdfViewerScreen> {
  String? _localPath;
  String? _error;
  int _pages = 0;
  int _currentPage = 0;
  bool _loading = true;
  bool _loadedFromCache = false;

  @override
  void initState() {
    super.initState();
    _loadOrDownloadPdf();
  }

  Future<File> _cacheFile() async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/cached_pdfs');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final fileName = 'paper_${widget.pdfUrl.hashCode.abs()}.pdf';
    return File('${dir.path}/$fileName');
  }

  Future<void> _loadOrDownloadPdf() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final file = await _cacheFile();
      if (await file.exists() && await file.length() > 100) {
        if (!mounted) return;
        setState(() {
          _localPath = file.path;
          _loadedFromCache = true;
          _loading = false;
        });
        return;
      }

      final response = await http
          .get(Uri.parse(widget.pdfUrl))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
        throw Exception('Server returned HTTP ${response.statusCode}');
      }
      final isPdf = response.bodyBytes.length > 4 &&
          response.bodyBytes[0] == 0x25 && // %
          response.bodyBytes[1] == 0x50 && // P
          response.bodyBytes[2] == 0x44 && // D
          response.bodyBytes[3] == 0x46; // F
      if (!isPdf) {
        throw Exception(
          'Publisher redirected to a web page instead of a direct PDF stream.',
        );
      }
      await file.writeAsBytes(response.bodyBytes, flush: true);
      if (!mounted) return;
      setState(() {
        _localPath = file.path;
        _loadedFromCache = false;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _openExternally() async {
    final uri = Uri.tryParse(widget.pdfUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 16),
            ),
            if (!_loading && _error == null)
              Text(
                _loadedFromCache ? 'Offline cached copy' : 'Saved for offline reading',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.primary,
                ),
              ),
          ],
        ),
        actions: [
          if (_pages > 0)
            Center(
              child: Padding(
                padding: const EdgeInsets.only(right: 8),
                child: Text(
                  '${_currentPage + 1} / $_pages',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
          IconButton(
            tooltip: 'Open externally',
            icon: const Icon(Icons.open_in_new_rounded),
            onPressed: _openExternally,
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Loading & caching open-access PDF...'),
                ],
              ),
            )
          : _error != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.picture_as_pdf_outlined, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'Could not open PDF inline',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(_error!, textAlign: TextAlign.center),
                        const SizedBox(height: 16),
                        FilledButton.icon(
                          onPressed: _openExternally,
                          icon: const Icon(Icons.open_in_browser_rounded),
                          label: const Text('Open in Browser'),
                        ),
                      ],
                    ),
                  ),
                )
              : PDFView(
                  filePath: _localPath!,
                  enableSwipe: true,
                  autoSpacing: true,
                  pageFling: true,
                  onRender: (pages) {
                    if (mounted) setState(() => _pages = pages ?? 0);
                  },
                  onPageChanged: (page, total) {
                    if (mounted) {
                      setState(() {
                        _currentPage = page ?? 0;
                        _pages = total ?? _pages;
                      });
                    }
                  },
                  onError: (err) {
                    if (mounted) setState(() => _error = err.toString());
                  },
                ),
    );
  }
}
