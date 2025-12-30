import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';

import '../../controllers/library_controller.dart';

class StatsTab extends StatelessWidget {
  const StatsTab({super.key});
  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<LibraryController>(context);
    final genreData = prov.books.isEmpty ? {} : prov.books.fold<Map<String, double>>({}, (map, b) { map[b.genre] = (map[b.genre] ?? 0) + 1; return map; });
    final totalBooks = prov.books.length;
    final authors = prov.books.map((b) => b.author).toSet().length;
    final pagesSum = prov.books.fold<int>(0, (s, b) => s + b.totalPages);

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
          _statCard('Livres', totalBooks.toString()),
          _statCard('Auteurs', authors.toString()),
          _statCard('Pages totales', pagesSum.toString()),
        ]),
        const SizedBox(height: 18),
        Expanded(
          child: genreData.isEmpty ? const Center(child: Text('Ajoutez des livres pour voir les stats')) : PieChart(PieChartData(
            sections: genreData.entries.map((e) {
              final color = Colors.primaries[e.key.length % Colors.primaries.length];
              return PieChartSectionData(value: e.value, title: e.key, radius: 60, color: color, titleStyle: const TextStyle(color: Colors.white));
            }).toList(),
            centerSpaceRadius: 40,
          )),
        ),
      ]),
    );
  }

  Widget _statCard(String title, String value) => Card(child: SizedBox(width: 110, height: 80, child: Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)), const SizedBox(height: 6), Text(title)]))));
}