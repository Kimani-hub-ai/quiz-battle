import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/game_mode.dart';
import 'stage_screen.dart';

class CategoryScreen extends StatelessWidget {
  final GameMode mode;
  const CategoryScreen({super.key, required this.mode});

  static const _palette = <MaterialColor>[
    Colors.orange,
    Colors.cyan,
    Colors.indigo,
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
      case 'History':
        return Icons.account_balance;
      case 'Psychology':
        return Icons.psychology;
      case 'Geography':
        return Icons.map;
      case 'Health':
        return Icons.favorite;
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
      case 'History':
        return Colors.brown;
      case 'Psychology':
        return Colors.pink;
      case 'Geography':
        return Colors.teal;
      case 'Health':
        return Colors.red;
      default:
        return _palette[index % _palette.length];
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = mode == GameMode.solo
        ? 'Solo: Pick a Topic'
        : 'Battle: Pick a Topic';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FutureBuilder<List<Map<String, Object?>>>(
        future: DatabaseHelper.instance.getCategorySummary(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final rows = snap.data!;
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 0.95,
            ),
            itemCount: rows.length,
            itemBuilder: (context, i) {
              final c = rows[i]['category'] as String;
              final n = rows[i]['n'] as int;
              final stages = rows[i]['stages'] as int;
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
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (_) => StageScreen(category: c, mode: mode),
                      ),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(_iconFor(c), size: 56, color: Colors.white),
                        const SizedBox(height: 10),
                        Text(
                          c,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text('$stages ${stages == 1 ? 'stage' : 'stages'}',
                            style: const TextStyle(
                                fontSize: 13, color: Colors.white70)),
                        Text('$n questions',
                            style: const TextStyle(
                                fontSize: 13, color: Colors.white70)),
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