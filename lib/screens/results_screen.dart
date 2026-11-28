import 'package:flutter/material.dart';
import '../models/game_mode.dart';
import '../models/player_result.dart';

class ResultsScreen extends StatelessWidget {
  final String category;
  final GameMode mode;
  final List<PlayerResult> results;

  const ResultsScreen({
    super.key,
    required this.category,
    required this.mode,
    required this.results,
  });

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final sorted = [...results]..sort((a, b) => b.score.compareTo(a.score));

    String headline;
    if (mode == GameMode.solo) {
      headline = '${sorted.first.correct}/${sorted.first.total} correct!';
    } else if (sorted.length > 1 && sorted[0].score == sorted[1].score) {
      headline = "It's a tie!";
    } else {
      headline = '${sorted.first.name} wins!';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('$category Results'),
        automaticallyImplyLeading: false,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            Icon(Icons.emoji_events, size: 96, color: scheme.primary),
            const SizedBox(height: 12),
            Text(headline,
                style:
                    const TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            for (var i = 0; i < sorted.length; i++)
              Card(
                child: ListTile(
                  leading: CircleAvatar(child: Text('${i + 1}')),
                  title: Text(sorted[i].name,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  subtitle: Text(
                      '${sorted[i].correct}/${sorted[i].total} correct'),
                  trailing: Text('${sorted[i].score}',
                      style: const TextStyle(
                          fontSize: 20, fontWeight: FontWeight.bold)),
                ),
              ),
            const Spacer(),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: FilledButton(
                onPressed: () =>
                    Navigator.popUntil(context, (route) => route.isFirst),
                child: const Text('Back to Home'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}