import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/game_mode.dart';
import '../widgets/name_dialog.dart';
import 'quiz_screen.dart';

class CategoryScreen extends StatelessWidget {
  final GameMode mode;
  const CategoryScreen({super.key, required this.mode});

  static const _palette = <MaterialColor>[
    Colors.orange,
    Colors.teal,
    Colors.pink,
    Colors.indigo,
    Colors.cyan,
    Colors.lime,
  ];

  IconData _iconFor(String category) {
    switch (category) {
      case 'General':
        return Icons.public;
      case 'Science':
        return Icons.science;
      case 'Tech':
        return Icons.computer;
      default:
        return Icons.quiz;
    }
  }

  MaterialColor _colorFor(String category, int index) {
    switch (category) {
      case 'General':
        return Colors.blue;
      case 'Science':
        return Colors.green;
      case 'Tech':
        return Colors.deepPurple;
      default:
        return _palette[index % _palette.length];
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = mode == GameMode.solo
        ? 'Solo: Pick a Category'
        : 'Battle: Pick a Category';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FutureBuilder<Map<String, int>>(
        future: DatabaseHelper.instance.getCategoryCounts(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final entries = snap.data!.entries.toList();
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.95,
            ),
            itemCount: entries.length,
            itemBuilder: (context, i) {
              final c = entries[i].key;
              final count = entries[i].value;
              final color = _colorFor(c, i);
              return Material(
                borderRadius: BorderRadius.circular(22),
                elevation: 4,
                child: Ink(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [color.shade400, color.shade700],
                    ),
                  ),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () async {
                      final names = await askPlayerNames(context, mode);
                      if (names == null || !context.mounted) return;
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => QuizScreen(
                            category: c,
                            mode: mode,
                            playerNames: names,
                          ),
                        ),
                      );
                    },
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_iconFor(c), size: 60, color: Colors.white),
                        const SizedBox(height: 12),
                        Text(
                          c,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '$count questions',
                          style: const TextStyle(
                              fontSize: 13, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}