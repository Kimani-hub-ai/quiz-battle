import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';
import '../models/player_result.dart';
import '../models/question.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._();
  DatabaseHelper._();

  Database? _db;

  Future<Database> get database async => _db ??= await _init();

  /// 3/5 correct = 1 star, 4/5 = 2 stars, 5/5 = 3 stars.
  static int starsFor(int correct, int total) {
    if (total == 0) return 0;
    final pct = correct / total;
    if (pct >= 1.0) return 3;
    if (pct >= 0.8) return 2;
    if (pct >= 0.6) return 1;
    return 0;
  }

  Future<Database> _init() async {
    final path = join(await getDatabasesPath(), 'quiz_battle.db');
    return openDatabase(
      path,
      version: 3,
      onCreate: (db, version) async {
        await _createQuestionTables(db);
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
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 3) {
          // Rebuild the question bank and stage progress (scores are kept).
          await db.execute('DROP TABLE IF EXISTS questions');
          await db.execute('DROP TABLE IF EXISTS stage_progress');
          await _createQuestionTables(db);
          await _seed(db);
        }
      },
    );
  }

  Future<void> _createQuestionTables(Database db) async {
    await db.execute('''
      CREATE TABLE questions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        category TEXT NOT NULL,
        stage TEXT NOT NULL,
        text TEXT NOT NULL,
        options TEXT NOT NULL,
        correct_index INTEGER NOT NULL,
        time_limit INTEGER NOT NULL,
        times_seen INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute('''
      CREATE TABLE IF NOT EXISTS stage_progress(
        category TEXT NOT NULL,
        stage TEXT NOT NULL,
        stars INTEGER NOT NULL,
        attempts INTEGER NOT NULL,
        PRIMARY KEY (category, stage)
      )
    ''');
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

  // ---------- Categories & stages ----------

  Future<List<String>> getCategories() async {
    final db = await database;
    final rows = await db
        .rawQuery('SELECT DISTINCT category FROM questions ORDER BY category');
    return rows.map((r) => r['category'] as String).toList();
  }

  Future<List<Map<String, Object?>>> getCategorySummary() async {
    final db = await database;
    return db.rawQuery('''
      SELECT category, COUNT(*) AS n, COUNT(DISTINCT stage) AS stages
      FROM questions GROUP BY category ORDER BY MIN(id)
    ''');
  }

  Future<List<Map<String, Object?>>> getStages(String category) async {
    final db = await database;
    return db.rawQuery('''
      SELECT q.stage AS stage, COUNT(*) AS n, MIN(q.id) AS first_id,
             COALESCE(p.stars, 0) AS stars
      FROM questions q
      LEFT JOIN stage_progress p
        ON p.category = q.category AND p.stage = q.stage
      WHERE q.category = ?
      GROUP BY q.stage
      ORDER BY first_id
    ''', [category]);
  }

  /// Least-seen questions first, so replaying a stage gives different ones.
  Future<List<Question>> getStageQuestions(String category, String stage,
      {int limit = 5}) async {
    final db = await database;
    final rows = await db.query(
      'questions',
      where: 'category = ? AND stage = ?',
      whereArgs: [category, stage],
      orderBy: 'times_seen ASC, RANDOM()',
      limit: limit,
    );
    return rows.map(Question.fromMap).toList();
  }

  Future<void> markSeen(List<int> ids) async {
    if (ids.isEmpty) return;
    final db = await database;
    final marks = List.filled(ids.length, '?').join(',');
    await db.rawUpdate(
        'UPDATE questions SET times_seen = times_seen + 1 WHERE id IN ($marks)',
        ids);
  }

  Future<void> saveStageProgress(
      String category, String stage, int correct, int total) async {
    final db = await database;
    final stars = starsFor(correct, total);
    final rows = await db.query('stage_progress',
        where: 'category = ? AND stage = ?', whereArgs: [category, stage]);
    if (rows.isEmpty) {
      await db.insert('stage_progress', {
        'category': category,
        'stage': stage,
        'stars': stars,
        'attempts': 1,
      });
    } else {
      final oldStars = rows.first['stars'] as int;
      final attempts = rows.first['attempts'] as int;
      await db.update(
        'stage_progress',
        {
          'stars': stars > oldStars ? stars : oldStars,
          'attempts': attempts + 1,
        },
        where: 'category = ? AND stage = ?',
        whereArgs: [category, stage],
      );
    }
  }

  // ---------- Questions & scores ----------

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
}