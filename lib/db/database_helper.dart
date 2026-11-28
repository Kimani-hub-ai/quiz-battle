import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/question.dart';
import '../models/player_result.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;

  Future<Database> get database async => _db ??= await _init();

  Future<Database> _init() async {
    final path = join(await getDatabasesPath(), 'quiz_battle.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE questions(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            category TEXT NOT NULL,
            text TEXT NOT NULL,
            options TEXT NOT NULL,
            correct_index INTEGER NOT NULL,
            time_limit INTEGER NOT NULL
          )
        ''');
        await db.execute('''
          CREATE TABLE scores(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            player TEXT NOT NULL,
            mode TEXT NOT NULL,
            category TEXT NOT NULL,
            score INTEGER NOT NULL,
            correct INTEGER NOT NULL,
            total INTEGER NOT NULL,
            played_at TEXT NOT NULL
          )
        ''');
        await _seed(db);
      },
    );
  }

  Future<void> _seed(Database db) async {
    final raw = await rootBundle.loadString('assets/questions.json');
    final List<dynamic> list = jsonDecode(raw);
    final batch = db.batch();
    for (final item in list) {
      batch.insert('questions', Question.fromJson(item).toMap());
    }
    await batch.commit(noResult: true);
  }

  Future<List<String>> getCategories() async {
    final db = await database;
    final rows =
        await db.rawQuery('SELECT DISTINCT category FROM questions ORDER BY category');
    return rows.map((r) => r['category'] as String).toList();
  }

  Future<List<Question>> getQuestions(String category, {int limit = 10}) async {
    final db = await database;
    final rows = await db.query(
      'questions',
      where: 'category = ?',
      whereArgs: [category],
      orderBy: 'RANDOM()',
      limit: limit,
    );
    return rows.map(Question.fromMap).toList();
  }

  Future<int> insertQuestion(Question q) async {
    final db = await database;
    return db.insert('questions', q.toMap());
  }

    Future<int> insertScore(PlayerResult r, String mode, String category) async {
    final db = await database;
    return db.insert('scores', {
      'player': r.name,
      'mode': mode,
      'category': category,
      'score': r.score,
      'correct': r.correct,
      'total': r.total,
      'played_at': DateTime.now().toIso8601String(),
    });
  }

    Future<List<Map<String, dynamic>>> getTopScores(
      {String? category, int limit = 20}) async {
    final db = await database;
    return db.query(
      'scores',
      where: category == null ? null : 'category = ?',
      whereArgs: category == null ? null : [category],
      orderBy: 'score DESC',
      limit: limit,
    );
  }

  Future<Map<String, dynamic>> getOverallStats() async {
    final db = await database;
    final r = await db.rawQuery('''
      SELECT COUNT(*) AS games,
             COALESCE(MAX(score), 0) AS best,
             COALESCE(SUM(correct), 0) AS correct,
             COALESCE(SUM(total), 0) AS total
      FROM scores
    ''');
    return r.first;
  }

    Future<Map<String, int>> getCategoryCounts() async {
    final db = await database;
    final rows = await db.rawQuery(
        'SELECT category, COUNT(*) AS n FROM questions GROUP BY category ORDER BY category');
    return {for (final r in rows) r['category'] as String: r['n'] as int};
  }
}