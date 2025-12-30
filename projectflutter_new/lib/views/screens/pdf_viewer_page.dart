import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:pdfx/pdfx.dart';

class PdfViewerPage extends StatefulWidget {
  final String? filePath; // local file path (picked or downloaded)
  final String? url; // remote url (uploaded storage URL)
  final String? assetPath; // asset path inside app, e.g., 'assets/pdfs/book1.pdf'

  const PdfViewerPage({super.key, this.filePath, this.url, this.assetPath})
      : assert(filePath != null || url != null || assetPath != null);

  @override
  State<PdfViewerPage> createState() => _PdfViewerPageState();
}

class _PdfViewerPageState extends State<PdfViewerPage> {
  PdfControllerPinch? _pdfController;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _openDocument();
  }

  Future<void> _openDocument() async {
    try {
      if (widget.filePath != null) {
        _pdfController = PdfControllerPinch(
          document: PdfDocument.openFile(widget.filePath!),
        );
      } else if (widget.assetPath != null) {
        // open from asset
        _pdfController = PdfControllerPinch(
          document: PdfDocument.openAsset(widget.assetPath!),
        );
      } else if (widget.url != null) {
        // remote http (used for uploaded storage URLs only)
        final resp = await http.get(Uri.parse(widget.url!));
        if (resp.statusCode == 200) {
          _pdfController = PdfControllerPinch(
            document: PdfDocument.openData(resp.bodyBytes),
          );
        } else {
          throw 'HTTP ${resp.statusCode}';
        }
      }

      setState(() {
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _loading = false;
        _error = 'Impossible d\'ouvrir le PDF: $e';
      });
    }
  }

  @override
  void dispose() {
    _pdfController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_error != null) return Scaffold(appBar: AppBar(title: const Text('PDF')), body: Center(child: Text(_error!)));
    return Scaffold(
      appBar: AppBar(title: const Text('Lecture PDF')),
      body: _pdfController == null
          ? const Center(child: Text('No PDF loaded'))
          : PdfViewPinch(controller: _pdfController!),
    );
  }
}