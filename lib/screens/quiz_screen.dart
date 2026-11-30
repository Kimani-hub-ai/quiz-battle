import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../db/database_helper.dart';
import '../models/game_mode.dart';
import '../models/player_result.dart';
import '../models/question.dart';
import 'results_screen.dart';

class QuizScreen extends StatefulWidget {
  final String category;
  final String stage;
  final GameMode mode;
  final List<String> playerNames;

  const QuizScreen({
    super.key,
    required this.category,
    required this.stage,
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
  String _feedback = '';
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
        .getStageQuestions(widget.category, widget.stage, limit: 5);
    await DatabaseHelper.instance.markSeen(qs.map((q) => q.id!).toList());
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
      _feedback = '';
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
      _feedback = isCorrect
          ? '+$points'
          : (index == -1 ? "Time's up!" : 'Wrong!');
      if (isCorrect) {
        _score += points;
        _correct++;
      }
    });

    Future.delayed(const Duration(milliseconds: 1300), () {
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
      if (widget.mode == GameMode.solo) {
        await DatabaseHelper.instance.saveStageProgress(
          widget.category,
          widget.stage,
          _results.first.correct,
          _results.first.total,
        );
      }
      if (!mounted) return;
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(
          builder: (_) => ResultsScreen(
            category: widget.category,
            stage: widget.stage,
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

  Widget _buildOption(int i, ColorScheme scheme) {
    final color = _optionColor(i);
    final isCorrectOption = _locked && i == _q.correctIndex;
    final isWrongPick = _locked && i == _selected && i != _q.correctIndex;
    const letters = ['A', 'B', 'C', 'D'];

    final button = SizedBox(
      height: 60,
      child: FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: color ?? scheme.secondaryContainer,
          foregroundColor:
              color != null ? Colors.white : scheme.onSecondaryContainer,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        onPressed: () => _answer(i),
        child: Row(
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: color != null ? Colors.white24 : scheme.surface,
              child: Text(
                letters[i],
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: color != null ? Colors.white : scheme.onSurface,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _q.options[i],
                textAlign: TextAlign.left,
                style: const TextStyle(fontSize: 17),
              ),
            ),
            if (isCorrectOption) const Icon(Icons.check_circle),
            if (isWrongPick) const Icon(Icons.cancel),
          ],
        ),
      ),
    );

    final animated = isWrongPick
        ? TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: const Duration(milliseconds: 450),
            builder: (context, v, child) => Transform.translate(
              offset: Offset(sin(v * pi * 5) * 10 * (1 - v), 0),
              child: child,
            ),
            child: button,
          )
        : button;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: AnimatedScale(
        scale: isCorrectOption ? 1.04 : 1.0,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOutBack,
        child: animated,
      ),
    );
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
        body: const Center(child: Text('No questions in this stage yet.')),
      );
    }

    final fraction = (_remaining / _q.timeLimit).clamp(0.0, 1.0);
    final timerColor = fraction < 0.3 ? Colors.red : scheme.primary;
    final feedbackColor =
        _selected == _q.correctIndex ? Colors.green : Colors.red;

    return Scaffold(
      appBar: AppBar(
        title: Text(
            '${widget.stage} · Q${_qIndex + 1}/${_questions.length}'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Chip(
                    avatar: const Icon(Icons.person, size: 18),
                    label: Text(widget.playerNames[_playerIndex]),
                  ),
                  Chip(
                    avatar:
                        const Icon(Icons.star, size: 18, color: Colors.amber),
                    label: Text('$_score',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Center(
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 84,
                        height: 84,
                        child: CircularProgressIndicator(
                          value: fraction,
                          strokeWidth: 8,
                          color: timerColor,
                          backgroundColor: scheme.surfaceContainerHighest,
                        ),
                      ),
                      Text(
                        '${_remaining.clamp(0, _q.timeLimit).ceil()}',
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: timerColor,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                height: 36,
                child: Center(
                  child: AnimatedOpacity(
                    opacity: _locked ? 1 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Text(
                      _feedback,
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: feedbackColor,
                      ),
                    ),
                  ),
                ),
              ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 350),
                transitionBuilder: (child, anim) => FadeTransition(
                  opacity: anim,
                  child: SlideTransition(
                    position: Tween<Offset>(
                      begin: const Offset(0.15, 0),
                      end: Offset.zero,
                    ).animate(anim),
                    child: child,
                  ),
                ),
                child: Card(
                  key: ValueKey('$_playerIndex-$_qIndex'),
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
              ),
              const SizedBox(height: 20),
              for (var i = 0; i < _q.options.length; i++)
                _buildOption(i, scheme),
            ],
          ),
        ),
      ),
    );
  }
}