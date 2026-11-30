import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/game_mode.dart';
import '../models/player_result.dart';
import 'quiz_screen.dart';

class ResultsScreen extends StatelessWidget {
  final String category;
  final String stage;
  final GameMode mode;
  final List<PlayerResult> results;

  const ResultsScreen({
    super.key,
    required this.category,
    required this.stage,
    required this.mode,
    required this.results,
  });

  String _rating(int correct, int total) {
    final pct = total == 0 ? 0 : correct * 100 / total;
    if (pct >= 90) return 'Genius!';
    if (pct >= 70) return 'Great job!';
    if (pct >= 50) return 'Not bad!';
    return 'Keep practicing!';
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...results]..sort((a, b) => b.score.compareTo(a.score));
    final top = sorted.first;

    String headline;
    String subtitle;
    if (mode == GameMode.solo) {
      headline = _rating(top.correct, top.total);
      subtitle = '${top.correct} of ${top.total} correct';
    } else if (sorted.length > 1 && sorted[0].score == sorted[1].score) {
      headline = "It's a tie!";
      subtitle = 'Evenly matched in $stage';
    } else {
      headline = '${top.name} wins!';
      subtitle = 'Champion of $stage';
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('$stage Results'),
        automaticallyImplyLeading: false,
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: 1),
                duration: const Duration(milliseconds: 900),
                curve: Curves.elasticOut,
                builder: (context, v, child) =>
                    Transform.scale(scale: v, child: child),
                child: const Icon(Icons.emoji_events,
                    size: 100, color: Colors.amber),
              ),
              const SizedBox(height: 8),
              Text(
                headline,
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 32, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(subtitle,
                  style: const TextStyle(fontSize: 16, color: Colors.grey)),
              if (mode == GameMode.solo) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var s = 1; s <= 3; s++)
                      Icon(
                        s <= DatabaseHelper.starsFor(top.correct, top.total)
                            ? Icons.star
                            : Icons.star_border,
                        size: 40,
                        color: Colors.amber,
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),
              Expanded(
                child: ListView(
                  children: [
                    for (var i = 0; i < sorted.length; i++)
                      Card(
                        color: sorted[i].score == top.score
                            ? Colors.amber.shade100
                            : null,
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: sorted[i].score == top.score
                                ? Colors.amber
                                : null,
                            child: sorted[i].score == top.score
                                ? const Icon(Icons.star, color: Colors.white)
                                : Text('${i + 1}'),
                          ),
                          title: Text(
                            sorted[i].name,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: Colors.black87),
                          ),
                          subtitle: Text(
                            '${sorted[i].correct}/${sorted[i].total} correct',
                            style: const TextStyle(color: Colors.black54),
                          ),
                          trailing: TweenAnimationBuilder<int>(
                            tween: IntTween(begin: 0, end: sorted[i].score),
                            duration: const Duration(milliseconds: 1200),
                            builder: (context, v, _) => Text(
                              '$v',
                              style: const TextStyle(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.black87),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: FilledButton.icon(
                  onPressed: () => Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(
                      builder: (_) => QuizScreen(
                        category: category,
                        stage: stage,
                        mode: mode,
                        playerNames: results.map((r) => r.name).toList(),
                      ),
                    ),
                  ),
                  icon: const Icon(Icons.replay),
                  label: const Text('Play Again'),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.list),
                  label: const Text('Back to Stages'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}