import 'package:flutter/material.dart';
import '../db/database_helper.dart';
import '../models/question.dart';

class AddQuestionScreen extends StatefulWidget {
  const AddQuestionScreen({super.key});

  @override
  State<AddQuestionScreen> createState() => _AddQuestionScreenState();
}

class _AddQuestionScreenState extends State<AddQuestionScreen> {
  final _formKey = GlobalKey<FormState>();
  final _category = TextEditingController();
  final _text = TextEditingController();
  final _options = List.generate(4, (_) => TextEditingController());
  int _correct = 0;
  int _time = 15;

  String? _required(String? v) =>
      (v == null || v.trim().isEmpty) ? 'Required' : null;

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    await DatabaseHelper.instance.insertQuestion(Question(
      category: _category.text.trim(),
      text: _text.text.trim(),
      options: _options.map((c) => c.text.trim()).toList(),
      correctIndex: _correct,
      timeLimit: _time,
    ));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Question saved!')));
    _text.clear();
    for (final c in _options) {
      c.clear();
    }
    setState(() => _correct = 0);
  }

  @override
  void dispose() {
    _category.dispose();
    _text.dispose();
    for (final c in _options) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Add Question')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _category,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(
                labelText: 'Category (existing or new)',
                border: OutlineInputBorder(),
              ),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _text,
              maxLines: 2,
              decoration: const InputDecoration(
                labelText: 'Question',
                border: OutlineInputBorder(),
              ),
              validator: _required,
            ),
            const SizedBox(height: 12),
            for (var i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: TextFormField(
                  controller: _options[i],
                  decoration: InputDecoration(
                    labelText: 'Option ${i + 1}',
                    border: const OutlineInputBorder(),
                  ),
                  validator: _required,
                ),
              ),
            const Text('Correct answer'),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: [
                for (var i = 0; i < 4; i++)
                  ButtonSegment(value: i, label: Text('${i + 1}')),
              ],
              selected: {_correct},
              onSelectionChanged: (s) => setState(() => _correct = s.first),
            ),
            const SizedBox(height: 16),
            const Text('Time limit (seconds)'),
            const SizedBox(height: 8),
            SegmentedButton<int>(
              segments: const [
                ButtonSegment(value: 10, label: Text('10')),
                ButtonSegment(value: 15, label: Text('15')),
                ButtonSegment(value: 20, label: Text('20')),
              ],
              selected: {_time},
              onSelectionChanged: (s) => setState(() => _time = s.first),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 52,
              child: FilledButton(
                onPressed: _save,
                child: const Text('Save Question'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}