import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/game_mode.dart';
import '../widgets/name_dialog.dart';
import 'quiz_screen.dart';

class StageScreen extends StatefulWidget {
  final String category;
  final GameMode mode;

  const StageScreen({super.key, required this.category, required this.mode});

  @override
  State<StageScreen> createState() => _StageScreenState();
}

class _StageScreenState extends State<StageScreen> {
  late Future<List<Map<String, Object?>>> _future;

  @override
  void initState() {
    super.initState();
    _future = DatabaseHelper.instance.getStages(widget.category);
  }

  void _refresh() {
    setState(() {
      _future = DatabaseHelper.instance.getStages(widget.category);
    });
  }

  String _level(int i) {
    if (i < 2) return 'Beginner';
    if (i < 4) return 'Easy';
    if (i < 6) return 'Intermediate';
    if (i < 8) return 'Advanced';
    return 'Expert';
  }

  Future<void> _play(String stage) async {
    final names = await askPlayerNames(context, widget.mode);
    if (names == null || !mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          category: widget.category,
          stage: stage,
          mode: widget.mode,
          playerNames: names,
        ),
      ),
    );
    if (mounted) _refresh();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.category)),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: _future,
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final stages = snap.data!;
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              const Padding(
                padding: EdgeInsets.only(bottom: 12),
                child: Text(
                  'Each round gives you 5 questions. Replay a stage to get '
                  'different ones. Earn a star to unlock the next stage.',
                  style: TextStyle(color: Colors.grey),
                ),
              ),
              for (var i = 0; i < stages.length; i++) _buildStage(stages, i),
            ],
          );
        },
      ),
    );
  }

  Widget _buildStage(List<Map<String, Object?>> stages, int i) {
    final name = stages[i]['stage'] as String;
    final n = stages[i]['n'] as int;
    final stars = stages[i]['stars'] as int;
    final unlocked = widget.mode == GameMode.battle ||
        i == 0 ||
        (stages[i - 1]['stars'] as int) >= 1;

    return Opacity(
      opacity: unlocked ? 1 : 0.5,
      child: Card(
        child: ListTile(
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          leading: CircleAvatar(
            child: unlocked
                ? Text('${i + 1}')
                : const Icon(Icons.lock, size: 18),
          ),
          title: Text(name,
              style: const TextStyle(fontWeight: FontWeight.w600)),
          subtitle: Text(unlocked
              ? '${_level(i)} · $n questions'
              : 'Earn a star on the previous stage'),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var s = 1; s <= 3; s++)
                Icon(
                  s <= stars ? Icons.star : Icons.star_border,
                  color: Colors.amber,
                  size: 22,
                ),
            ],
          ),
          onTap: unlocked
              ? () => _play(name)
              : () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content:
                            Text('Earn at least 1 star on the previous stage.')),
                  ),
        ),
      ),
    );
  }
}