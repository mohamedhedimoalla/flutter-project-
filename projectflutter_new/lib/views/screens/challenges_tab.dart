import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../controllers/library_controller.dart';

class ChallengesTab extends StatefulWidget {
  const ChallengesTab({super.key});
  @override
  State<ChallengesTab> createState() => _ChallengesTabState();
}
class _ChallengesTabState extends State<ChallengesTab> {
  final _monthlyCtrl = TextEditingController();
  final _yearlyCtrl = TextEditingController();

  @override
  Widget build(BuildContext context) {
    final prov = Provider.of<LibraryController>(context);
    final meta = prov.meta;
    _monthlyCtrl.text = meta.monthlyGoalMinutes.toString();
    _yearlyCtrl.text = meta.yearlyGoalBooks.toString();

    final monthlyProgress = meta.monthlyGoalMinutes > 0 ? (meta.totalReadingMinutes / meta.monthlyGoalMinutes).clamp(0, 1).toDouble() : 0.0;
    final yearlyProgress = meta.yearlyGoalBooks > 0 ? (meta.booksReadCount / meta.yearlyGoalBooks).clamp(0, 1).toDouble() : 0.0;

    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(children: [
        Text('Objectifs', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          const Text('Objectif mensuel (minutes)'),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: monthlyProgress),
          const SizedBox(height: 8),
          TextField(controller: _monthlyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Minutes par mois')),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: () async {
            final val = int.tryParse(_monthlyCtrl.text) ?? 0;
            await prov.setMonthlyGoal(val);
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Objectif mensuel mis à jour')));
          }, child: const Text('Enregistrer')),
        ]))),
        const SizedBox(height: 12),
        Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
          const Text('Objectif annuel (livres)'),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: yearlyProgress),
          const SizedBox(height: 8),
          TextField(controller: _yearlyCtrl, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Livres par an')),
          const SizedBox(height: 8),
          ElevatedButton(onPressed: () async {
            final val = int.tryParse(_yearlyCtrl.text) ?? 0;
            await prov.setYearlyGoalBooks(val);
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Objectif annuel mis à jour')));
          }, child: const Text('Enregistrer')),
        ]))),
        const SizedBox(height: 12),
        Expanded(child: ListView(
          children: prov.getAchievements().map((a) {
            final unlocked = a['unlocked'] as bool;
            return ListTile(leading: Icon(unlocked ? Icons.emoji_events : Icons.lock), title: Text(a['title']), subtitle: Text(a['desc']), trailing: unlocked ? const Text('Déverrouillé') : null);
          }).toList(),
        )),
      ]),
    );
  }
}