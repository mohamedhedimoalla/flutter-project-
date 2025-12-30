import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/library_controller.dart';
import '../../models/book.dart';
import '../widgets/dialogs.dart';
import 'book_detail_screen.dart';

class LibraryTab extends StatefulWidget {
  const LibraryTab({super.key});
  @override
  State<LibraryTab> createState() => _LibraryTabState();
}
class _LibraryTabState extends State<LibraryTab> {
  String _search = '';
  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<LibraryController>(context);
    return Column(children: [
      Padding(
        padding: const EdgeInsets.all(8.0),
        child: SizedBox(
          height: 44,
          child: ListView(scrollDirection: Axis.horizontal, children: [
            _filterChip(context, 'Tout', null, prov),
            _filterChip(context, 'À lire', ReadingStatus.toRead, prov),
            _filterChip(context, 'En cours', ReadingStatus.reading, prov),
            _filterChip(context, 'Terminé', ReadingStatus.finished, prov),
            const SizedBox(width: 10),
            // shelves quick chips
            ...['To Read','Reading','Read','Favorites','Wishlist'].map((s) => Padding(padding: const EdgeInsets.only(right: 6), child: ActionChip(label: Text(s), onPressed: () {
              prov.setShelfFilter(s == 'To Read' ? '' : s); // empty string = show all in list with other filters
            }))),
          ]),
        ),
      ),
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: TextField(
          decoration: const InputDecoration(hintText: 'Rechercher un livre...', prefixIcon: Icon(Icons.search), border: OutlineInputBorder()),
          onChanged: (v) {
            setState(() => _search = v);
            prov.setSearch(v);
          },
          controller: TextEditingController(text: _search),
        ),
      ),
      Expanded(
        child: prov.books.isEmpty ? const Center(child: Text('Aucun livre trouvé')) : ListView.builder(
          itemCount: prov.books.length,
          itemBuilder: (context, i) {
            final b = prov.books[i];
            return ListTile(
              leading: Container(width: 44, height: 64, color: Colors.grey[200], child: b.coverUrl != null ? Image.network(b.coverUrl!, fit: BoxFit.cover) : const Icon(Icons.book, color: Colors.grey)),
              title: Text(b.title, style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text('${b.author} • ${b.shelf}'),
              trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                IconButton(icon: Icon(b.wishlist ? Icons.favorite : Icons.favorite_border, color: b.wishlist ? Colors.red : null), onPressed: () => prov.toggleWishlist(b)),
                IconButton(icon: const Icon(Icons.more_vert), onPressed: () => _showBookActions(context, b)),
              ]),
              onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookDetailScreen(book: b))),
            );
          },
        )
      ),
    ]);
  }

  Widget _filterChip(BuildContext context, String label, ReadingStatus? status, LibraryController prov) {
    final isSelected = prov.statusFilter == status;
    return Padding(padding: const EdgeInsets.only(right: 8), child: FilterChip(label: Text(label), selected: isSelected, onSelected: (_) => prov.setStatusFilter(status)));
  }

  void _showBookActions(BuildContext ctx, Book b) {
    showModalBottomSheet(context: ctx, builder: (context) {
      return SafeArea(child: Wrap(children: [
        ListTile(leading: const Icon(Icons.edit), title: const Text('Modifier'), onTap: () { Navigator.pop(context); showBookDialog(ctx, b); }),
        ListTile(leading: const Icon(Icons.delete), title: const Text('Supprimer'), onTap: () { Navigator.pop(context); Provider.of<LibraryController>(ctx, listen: false).deleteBook(b.id); }),
        ListTile(leading: const Icon(Icons.swap_horiz), title: const Text('Déplacer vers...'), onTap: () {
          Navigator.pop(context);
          _showMoveSheet(ctx, b);
        }),
        // NOTE: Removed 'Ajouter un lien PDF' option (user requested no URL input UI).
      ]));
    });
  }

  void _showMoveSheet(BuildContext ctx, Book b) {
    showModalBottomSheet(context: ctx, builder: (c) {
      return SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
        ListTile(title: const Text('To Read'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'To Read'); Navigator.pop(c); }),
        ListTile(title: const Text('Reading'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Reading'); Navigator.pop(c); }),
        ListTile(title: const Text('Read'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Read'); Navigator.pop(c); }),
        ListTile(title: const Text('Favorites'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Favorites'); Navigator.pop(c); }),
        ListTile(title: const Text('Wishlist'), onTap: () { Provider.of<LibraryController>(ctx, listen: false).moveBookToShelf(b, 'Wishlist'); Navigator.pop(c); }),
      ]));
    });
  }
}