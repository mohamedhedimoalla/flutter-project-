import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/book.dart';
import '../../controllers/library_controller.dart';

// ===========================
// Add / Edit dialog (cover + shelf + wishlist + upload PDF)
// NOTE: removed the "enter URL" input here as requested.
// ===========================
Future<void> showBookDialog(BuildContext context, Book? book) async {
  final titleCtrl = TextEditingController(text: book?.title ?? '');
  final authorCtrl = TextEditingController(text: book?.author ?? '');
  final genreCtrl = TextEditingController(text: book?.genre ?? 'Roman');
  final pagesCtrl = TextEditingController(text: (book?.totalPages ?? 0).toString());
  final notesCtrl = TextEditingController(text: book?.notes ?? '');
  String shelf = book?.shelf ?? 'To Read';
  bool wishlist = book?.wishlist ?? false;
  bool uploading = false;

  final prov = Provider.of<LibraryController>(context, listen: false);

  await showDialog(context: context, builder: (ctx) => StatefulBuilder(builder: (ctx2, setState) => AlertDialog(
    title: Text(book == null ? 'Ajouter un livre' : 'Modifier'),
    content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
      TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Titre')),
      TextField(controller: authorCtrl, decoration: const InputDecoration(labelText: 'Auteur')),
      Row(children: [
        Expanded(child: TextField(controller: genreCtrl, decoration: const InputDecoration(labelText: 'Genre'))),
        const SizedBox(width: 10),
        Expanded(child: TextField(controller: pagesCtrl, decoration: const InputDecoration(labelText: 'Pages'), keyboardType: TextInputType.number)),
      ]),
      const SizedBox(height: 8),
      TextField(controller: notesCtrl, decoration: const InputDecoration(labelText: 'Notes'), maxLines: 3),
      const SizedBox(height: 8),
      DropdownButtonFormField<String>(
        initialValue: shelf,
        items: ['To Read','Reading','Read','Favorites','Wishlist'].map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
        onChanged: (v) => setState(() => shelf = v ?? 'To Read'),
        decoration: const InputDecoration(labelText: 'Shelf'),
      ),
      Row(children: [
        Checkbox(value: wishlist, onChanged: (v) => setState(() => wishlist = v ?? false)),
        const Text('Wishlist'),
      ]),
      const SizedBox(height: 8),
      if (uploading) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
    ])),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx2), child: const Text('Annuler')),
      ElevatedButton(onPressed: () async {
        if (titleCtrl.text.trim().isEmpty || authorCtrl.text.trim().isEmpty) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Titre et auteur requis')));
          return;
        }
        setState(() => uploading = true);

        String? coverUrl = book?.coverUrl;

        final newBook = Book(
          id: book?.id ?? '',
          title: titleCtrl.text.trim(),
          author: authorCtrl.text.trim(),
          genre: genreCtrl.text.trim(),
          totalPages: int.tryParse(pagesCtrl.text) ?? 0,
          pagesRead: book?.pagesRead ?? 0,
          status: book?.status ?? ReadingStatus.toRead,
          notes: notesCtrl.text.trim(),
          dateAdded: book?.dateAdded ?? DateTime.now(),
          coverUrl: coverUrl,
          shelf: shelf,
          wishlist: wishlist,
          readingMinutes: book?.readingMinutes ?? 0,
          pdfUrl: book?.pdfUrl,
        );

        try {
          if (book == null) {
            await prov.addBook(newBook);
          } else {
            await prov.updateBook(newBook);
          }
          if (context.mounted) Navigator.pop(ctx2);
        } catch (e) {
          if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Erreur sauvegarde: $e')));
        } finally {
          setState(() => uploading = false);
        }
      }, child: const Text('Enregistrer')),
    ],
  )));
}