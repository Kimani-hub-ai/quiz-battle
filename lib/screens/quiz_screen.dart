import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../models/game_mode.dart';
import '../models/player_result.dart';
import '../models/question.dart';
import 'results_screen.dart';

class QuizScreen extends StatefulWidget {
  final String category;
  final GameMode mode;
  final List<String> playerNames;

  const QuizScreen({
    super.key,
    required this.category,
    required this.mode,
    required this.playerNames,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  List<Question> _questions = [];
  bool _loading = true;
  int _playerIndex = 0;
  int _qIndex = 0;
  int _score = 0;
  int _correct = 0;
  int? _selected;
  bool _locked = false;
  double _remaining = 0;
  Timer? _timer;
  final List<PlayerResult> _results = [];

  Question get _q => _questions[_qIndex];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final qs = await DatabaseHelper.instance
        .getQuestions(widget.category, limit: 10);
    if (!mounted) return;
    setState(() {
      _questions = qs;
      _loading = false;
    });
    if (qs.isNotEmpty) _startQuestion();
  }

  void _startQuestion() {
    _timer?.cancel();
    setState(() {
      _selected = null;
      _locked = false;
      _remaining = _q.timeLimit.toDouble();
    });
    _timer = Timer.periodic(const Duration(milliseconds: 100), (t) {
      if (!mounted) return;
      setState(() => _remaining -= 0.1);
      if (_remaining <= 0) {
        t.cancel();
        _answer(-1); // timed out
      }
    });
  }

  void _answer(int index) {
    if (_locked) return;
    _timer?.cancel();

    final timeTaken =
        (_q.timeLimit - _remaining).clamp(0, _q.timeLimit).toDouble();
    final isCorrect = index == _q.correctIndex;
    var points = 0;
    if (isCorrect) {
      points = (1000 - (timeTaken / _q.timeLimit) * 500).round();
      HapticFeedback.lightImpact();
    } else {
      HapticFeedback.heavyImpact();
    }

    setState(() {
      _locked = true;
      _selected = index;
      if (isCorrect) {
        _score += points;
        _correct++;
      }
    });

    Future.delayed(const Duration(milliseconds: 1200), () {
      if (mounted) _next();
    });
  }

  Future<void> _next() async {
    if (_qIndex < _questions.length - 1) {
      _qIndex++;
      _startQuestion();
      return;
    }

    _results.add(PlayerResult(
      name: widget.playerNames[_playerIndex],
      score: _score,
      correct: _correct,
      total: _questions.length,
    ));

    if (_playerIndex < widget.playerNames.length - 1) {
      _playerIndex++;
      await showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Pass the phone'),
          content: Text(
              "${widget.playerNames[_playerIndex]}, you're up! Same questions, same clock."),
          actions: [
            FilledButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text("I'm ready"),
            ),
          ],
        ),
      );
      if (!mounted) return;
      _qIndex = 0;
      _score = 0;
      _correct = 0;
      _startQuestion();
    } else {
      for (final r in _results) {
        await DatabaseHelper.instance
            .insertScore(r, widget.mode.name, widget.category);
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultsScreen(
            category: widget.category,
            mode: widget.mode,
            results: _results,
          ),
        ),
      );
    }
  }

  Color? _optionColor(int i) {
    if (!_locked) return null;
    if (i == _q.correctIndex) return Colors.green;
    if (i == _selected) return Colors.red;
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;

    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (_questions.isEmpty) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(child: Text('No questions in this category yet.')),
      );
    }

    final fraction = (_remaining / _q.timeLimit).clamp(0.0, 1.0);
    final timerColor = fraction < 0.3 ? Colors.red : scheme.primary;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            '${widget.playerNames[_playerIndex]} · Q${_qIndex + 1}/${_questions.length}'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: Text('$_score pts',
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: LinearProgressIndicator(
                value: fraction,
                minHeight: 12,
                color: timerColor,
                backgroundColor: scheme.surfaceContainerHighest,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              '${_remaining.clamp(0, _q.timeLimit).ceil()}s',
              textAlign: TextAlign.center,
              style: TextStyle(
                  fontSize: 18, fontWeight: FontWeight.bold, color: timerColor),
            ),
            const SizedBox(height: 16),
            Card(
              color: scheme.primaryContainer,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20)),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _q.text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                      fontSize: 22, fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(height: 24),
            for (var i = 0; i < _q.options.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: SizedBox(
                  height: 56,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          _optionColor(i) ?? scheme.secondaryContainer,
                      foregroundColor: _optionColor(i) != null
                          ? Colors.white
                          : scheme.onSecondaryContainer,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                    onPressed: () => _answer(i),
                    child: Text(_q.options[i],
                        style: const TextStyle(fontSize: 17)),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}