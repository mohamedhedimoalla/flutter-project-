import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/library_controller.dart';
import '../../models/book.dart';
import '../widgets/dialogs.dart';
import 'pdf_viewer_page.dart';

class BookDetailScreen extends StatefulWidget {
  final Book book;
  const BookDetailScreen({super.key, required this.book});
  @override
  State<BookDetailScreen> createState() => _BookDetailScreenState();
}
class _BookDetailScreenState extends State<BookDetailScreen> {
  late Book book;
  bool _timerRunning = false;
  late LibraryController _libraryController;
  DateTime? _sessionStartTime;
  int _sessionMinutes = 0;
  Timer? _uiUpdateTimer;

  @override
  void initState() {
    super.initState();
    book = widget.book;
    _libraryController = Provider.of<LibraryController>(context, listen: false);
    _libraryController.addListener(_onLibraryChanged);
  }

  @override
  void dispose() {
    _libraryController.removeListener(_onLibraryChanged);
    _uiUpdateTimer?.cancel();
    super.dispose();
  }

  void _onLibraryChanged() {
    // Update the local book with the latest data from the controller
    final updatedBook = _libraryController.books.firstWhere(
      (b) => b.id == book.id,
      orElse: () => book, // fallback to current book if not found
    );
    if (mounted) {
      setState(() {
        book = updatedBook;
      });
    }
  }

  void _startTimer() {
    final prov = Provider.of<LibraryController>(context, listen: false);
    prov.startReadingTimer(book.id);
    _sessionStartTime = DateTime.now();
    _sessionMinutes = 0;
    
    // Start UI update timer to show current session time
    _uiUpdateTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && _sessionStartTime != null) {
        setState(() {
          _sessionMinutes = DateTime.now().difference(_sessionStartTime!).inMinutes;
        });
      }
    });
    
    setState(() {
      _timerRunning = true;
    });
  }

  Future<void> _stopTimer() async {
    final prov = Provider.of<LibraryController>(context, listen: false);
    await prov.stopReadingTimerAndSave();
    
    // Stop UI update timer
    _uiUpdateTimer?.cancel();
    _uiUpdateTimer = null;
    
    // Refresh book data to show updated reading minutes
    final updatedBook = prov.books.firstWhere(
      (b) => b.id == book.id,
      orElse: () => book, // fallback to current book if not found
    );
    
    setState(() {
      _timerRunning = false;
      _sessionStartTime = null;
      _sessionMinutes = 0;
      book = updatedBook;
    });
  }

  // open PDF in-app (handles asset://, http(s), and local file paths)
  Future<void> _openPdf() async {
    if (book.pdfUrl == null || book.pdfUrl!.isEmpty) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text("No PDF found.")));
      return;
    }

    final p = book.pdfUrl!;

    // 1) Asset PDF
    if (p.startsWith('asset://')) {
      final assetPath = p.replaceFirst('asset://', '');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerPage(assetPath: assetPath),
        ),
      );
      return;
    }

    // 2) Local file path
    if (File(p).existsSync()) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerPage(filePath: p),
        ),
      );
      return;
    }

    // 3) HTTP(S) link (uploaded storage URL) — allowed (no user manual URL entry)
    if (p.startsWith("http://") || p.startsWith("https://")) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => PdfViewerPage(url: p),
        ),
      );
      return;
    }

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text("Invalid PDF link")));
  }

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<LibraryController>(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(book.title),
        actions: [
          IconButton(icon: const Icon(Icons.delete), onPressed: () { prov.deleteBook(book.id); Navigator.pop(context); }),
          IconButton(icon: const Icon(Icons.edit), onPressed: () => showBookDialog(context, book)),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(18),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            book.coverUrl != null ? Image.network(book.coverUrl!, width: 90, height: 140, fit: BoxFit.cover) : Container(width: 90, height: 140, color: Colors.grey[200], child: const Icon(Icons.image, size: 48, color: Colors.grey)),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(book.title, style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text(book.author, style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.grey)),
              const SizedBox(height: 8),
              Wrap(spacing: 8, children: [
                Chip(label: Text(book.genre)),
                Chip(label: Text(book.shelf)),
                if (book.wishlist) const Chip(label: Text('Wishlist')),
              ]),
            ])),

          ]),
          const SizedBox(height: 12),
          Row(children: [
            ElevatedButton.icon(icon: Icon(_timerRunning ? Icons.stop : Icons.play_arrow), label: Text(_timerRunning ? 'Stop' : 'Start'), onPressed: () async {
              if (_timerRunning) {
                await _stopTimer();
              } else {
                _startTimer();
              }
            }),
            const SizedBox(width: 8),
            Text('Temps total: ${book.readingMinutes + (_timerRunning ? _sessionMinutes : 0)} min'),
          ]),
          const Divider(height: 28),
          Text('Progression', style: Theme.of(context).textTheme.titleMedium),
          Slider(value: book.pagesRead.toDouble(), min: 0, max: (book.totalPages > 0 ? book.totalPages.toDouble() : 100), onChanged: (v) async {
            setState(() => book.pagesRead = v.toInt());
            if (book.pagesRead >= book.totalPages && book.totalPages > 0) {
              book.status = ReadingStatus.finished;
            } else if (book.pagesRead > 0) {
              book.status = ReadingStatus.reading;
            }
            await prov.updateBook(book);
          }),
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('${book.pagesRead} / ${book.totalPages} pages'),
            DropdownButton<ReadingStatus>(value: book.status, items: ReadingStatus.values.map((s) => DropdownMenuItem(value: s, child: Text(s.name.toUpperCase()))).toList(), onChanged: (val) async { if (val != null) { setState(() => book.status = val); await prov.updateBook(book); } })
          ]),
          const Divider(height: 28),
          Text('Notes', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Container(width: double.infinity, padding: const EdgeInsets.all(12), color: Colors.grey[100], child: Text(book.notes.isNotEmpty ? book.notes : 'Aucune note.')),
          const SizedBox(height: 12),

          // --- PDF controls: pick/upload/open viewer ---
          const Divider(height: 12),
          Text('PDF / Lecteur', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 8),
          Row(children: [
            ElevatedButton.icon(
              icon: const Icon(Icons.picture_as_pdf),
              label: const Text('Ouvrir PDF'),
              onPressed: _openPdf,
            ),
          ]),
          if (book.pdfUrl != null) Padding(padding: const EdgeInsets.only(top: 8.0), child: Text('PDF lié: ${book.pdfUrl}', maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12))),
        ]),
      ),
      floatingActionButton: FloatingActionButton(
        tooltip: 'Déplacer shelf',
        onPressed: () => _showMoveShelfSheet(context, book),
        child: const Icon(Icons.swap_horiz),
      ),
    );
  }

  void _showMoveShelfSheet(BuildContext ctx, Book b) {
    showModalBottomSheet(context: ctx, builder: (_) => SafeArea(child: Wrap(children: [
      ListTile(title: const Text('To Read'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'To Read'); Navigator.pop(ctx); }),
      ListTile(title: const Text('Reading'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Reading'); Navigator.pop(ctx); }),
      ListTile(title: const Text('Read'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Read'); Navigator.pop(ctx); }),
      ListTile(title: const Text('Favorites'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Favorites'); Navigator.pop(ctx); }),
      ListTile(title: const Text('Wishlist'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Wishlist'); Navigator.pop(ctx); }),
    ])));
  }
}