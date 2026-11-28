import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/game_mode.dart';
import '../widgets/name_dialog.dart';
import 'quiz_screen.dart';

class CategoryScreen extends StatelessWidget {
  final GameMode mode;
  const CategoryScreen({super.key, required this.mode});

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

  @override
  Widget build(BuildContext context) {
    final title = mode == GameMode.solo
        ? 'Solo: Pick a Category'
        : 'Battle: Pick a Category';
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: FutureBuilder<List<String>>(
        future: DatabaseHelper.instance.getCategories(),
        builder: (context, snap) {
          if (snap.hasError) return Center(child: Text('Error: ${snap.error}'));
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final categories = snap.data!;
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1,
            ),
            itemCount: categories.length,
            itemBuilder: (context, i) {
              final c = categories[i];
              return Card(
                elevation: 3,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20)),
                child: InkWell(
                  borderRadius: BorderRadius.circular(20),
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
                      Icon(_iconFor(c),
                          size: 56,
                          color: Theme.of(context).colorScheme.primary),
                      const SizedBox(height: 12),
                      Text(c,
                          style: const TextStyle(
                              fontSize: 20, fontWeight: FontWeight.w600)),
                    ],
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