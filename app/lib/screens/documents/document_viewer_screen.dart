import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_pdfview/flutter_pdfview.dart';
import 'package:get/get.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../../utils/colors.dart';
import '../../widgets/custom_app_bar.dart';

class DocumentViewerScreen extends StatefulWidget {
  const DocumentViewerScreen({super.key});

  @override
  State<DocumentViewerScreen> createState() => _DocumentViewerScreenState();
}

class _DocumentViewerScreenState extends State<DocumentViewerScreen> {
  String? _url;
  String _title = 'Document';
  bool _isLoading = true;
  String? _localPath;
  String? _error;

  @override
  void initState() {
    super.initState();
    final args = Get.arguments;
    if (args is Map) {
      _url = args['url'];
      _title = args['title'] ?? 'Document';
    } else if (args is String) {
      _url = args;
    }
    _loadDocument();
  }

  Future<void> _loadDocument() async {
    if (_url == null || _url!.isEmpty) {
      setState(() {
        _error = 'No document URL provided';
        _isLoading = false;
      });
      return;
    }

    final url = _url!.toLowerCase();

    // If it's an image, no download needed
    if (url.endsWith('.jpg') || url.endsWith('.jpeg') || url.endsWith('.png') || url.endsWith('.gif')) {
      setState(() => _isLoading = false);
      return;
    }

    // Download PDF to temp file
    if (url.endsWith('.pdf')) {
      try {
        final response = await http.get(Uri.parse(_url!));
        if (response.statusCode == 200) {
          final dir = await getTemporaryDirectory();
          final file = File('${dir.path}/doc_${DateTime.now().millisecondsSinceEpoch}.pdf');
          await file.writeAsBytes(response.bodyBytes);
          setState(() {
            _localPath = file.path;
            _isLoading = false;
          });
        } else {
          setState(() {
            _error = 'Failed to load document (${response.statusCode})';
            _isLoading = false;
          });
        }
      } catch (e) {
        setState(() {
          _error = 'Failed to load document: $e';
          _isLoading = false;
        });
      }
      return;
    }

    // Unknown format
    setState(() {
      _error = 'Unsupported document format';
      _isLoading = false;
    });
  }

  bool get _isImage {
    if (_url == null) return false;
    final url = _url!.toLowerCase();
    return url.endsWith('.jpg') || url.endsWith('.jpeg') || url.endsWith('.png') || url.endsWith('.gif');
  }

  bool get _isPdf {
    return _url != null && _url!.toLowerCase().endsWith('.pdf');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: CustomAppBar(title: _title),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.error_outline, size: 48, color: AppColors.textHint),
                      const SizedBox(height: 16),
                      Text(_error!, style: TextStyle(color: AppColors.textSecondary)),
                    ],
                  ),
                )
              : _buildViewer(),
    );
  }

  Widget _buildViewer() {
    if (_isImage) {
      return InteractiveViewer(
        minScale: 0.5,
        maxScale: 4.0,
        child: Center(
          child: Image.network(
            _url!,
            fit: BoxFit.contain,
            loadingBuilder: (ctx, child, progress) {
              if (progress == null) return child;
              return Center(child: CircularProgressIndicator(
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded / progress.expectedTotalBytes!
                    : null,
              ));
            },
            errorBuilder: (_, __, ___) => const Center(
              child: Text('Failed to load image'),
            ),
          ),
        ),
      );
    }

    if (_isPdf && _localPath != null) {
      return PDFView(
        filePath: _localPath!,
        enableSwipe: true,
        swipeHorizontal: false,
        autoSpacing: true,
        pageFling: true,
      );
    }

    return const Center(child: Text('Cannot display this document'));
  }
}
