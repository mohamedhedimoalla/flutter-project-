import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/library_controller.dart';
import '../../models/book.dart';
import 'book_detail_screen.dart';

class ShelvesTab extends StatelessWidget {
  const ShelvesTab({super.key});
  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<LibraryController>(context);
    final map = <String, List<Book>>{};
    for (var b in prov.books) {
      map.putIfAbsent(b.shelf, () => []).add(b);
    }
    final keys = map.keys.toList();
    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: keys.length,
      itemBuilder: (ctx, i) {
        final shelf = keys[i];
        final list = map[shelf]!;
        return Card(
          child: ListTile(
            title: Text('$shelf (${list.length})'),
            subtitle: list.isEmpty ? null : Text(list.map((b) => b.title).take(3).join(', ')),
            onTap: () => Navigator.push(ctx, MaterialPageRoute(builder: (_) => ShelfDetailScreen(shelf: shelf, books: list))),
          ),
        );
      },
    );
  }
}

class ShelfDetailScreen extends StatelessWidget {
  final String shelf;
  final List<Book> books;
  const ShelfDetailScreen({super.key, required this.shelf, required this.books});
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(shelf)),
      body: ListView.builder(itemCount: books.length, itemBuilder: (ctx, i) {
        final b = books[i];
        return ListTile(title: Text(b.title), subtitle: Text(b.author), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookDetailScreen(book: b))));
      }),
    );
  }
}