import 'package:flutter/material.dart';
import '../models/game_mode.dart';

Future<List<String>?> askPlayerNames(BuildContext context, GameMode mode) {
  final count = mode == GameMode.solo ? 1 : 2;
  final controllers = List.generate(count, (_) => TextEditingController());

  return showDialog<List<String>>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(count == 1 ? 'Your name' : 'Player names'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < count; i++)
            Padding(
              padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
              child: TextField(
                controller: controllers[i],
                textCapitalization: TextCapitalization.words,
                decoration: InputDecoration(
                  labelText: count == 1 ? 'Name' : 'Player ${i + 1}',
                  border: const OutlineInputBorder(),
                ),
              ),
            ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            final names = [
              for (var i = 0; i < count; i++)
                controllers[i].text.trim().isEmpty
                    ? 'Player ${i + 1}'
                    : controllers[i].text.trim(),
            ];
            Navigator.pop(ctx, names);
          },
          child: const Text('Start'),
        ),
      ],
    ),
  );
}