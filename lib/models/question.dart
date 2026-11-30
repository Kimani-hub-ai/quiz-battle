import 'dart:convert';

class Question {
  final int? id;
  final String category;
  final String stage;
  final String text;
  final List<String> options;
  final int correctIndex;
  final int timeLimit;

  Question({
    this.id,
    required this.category,
    this.stage = 'Custom',
    required this.text,
    required this.options,
    required this.correctIndex,
    this.timeLimit = 15,
  });

  Map<String, dynamic> toMap() => {
        'category': category,
        'stage': stage,
        'text': text,
        'options': jsonEncode(options),
        'correct_index': correctIndex,
        'time_limit': timeLimit,
      };

  factory Question.fromMap(Map<String, dynamic> m) => Question(
        id: m['id'] as int?,
        category: m['category'] as String,
        stage: m['stage'] as String,
        text: m['text'] as String,
        options: List<String>.from(jsonDecode(m['options'] as String)),
        correctIndex: m['correct_index'] as int,
        timeLimit: m['time_limit'] as int,
      );

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        category: j['category'] as String,
        stage: (j['stage'] ?? 'Basics') as String,
        text: j['text'] as String,
        options: List<String>.from(j['options']),
        correctIndex: j['correct'] as int,
        timeLimit: (j['time'] ?? 15) as int,
      );
}