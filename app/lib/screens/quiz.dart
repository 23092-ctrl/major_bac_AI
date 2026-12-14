import 'package:flutter/material.dart';

import '../curriculum.dart';
import '../engine.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets.dart';
import 'lesson.dart';

class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.state});
  final AppState state;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  String? _chapter;
  String? _subject;
  String? _shown; // the chapter picked in the list
  Quiz? _quiz;
  int? _picked;
  bool _loading = false;
  int _right = 0, _total = 0;

  @override
  void initState() {
    super.initState();
    widget.state.practice.addListener(_fromSyllabus);
  }

  @override
  void dispose() {
    widget.state.practice.removeListener(_fromSyllabus);
    super.dispose();
  }

  void _fromSyllabus() {
    final c = widget.state.practice.value;
    if (c != null) {
      widget.state.practice.value = null;
      _start(c);
    }
  }

  Future<void> _start(String chapter) async {
    setState(() {
      _chapter = chapter;
      _loading = true;
      _picked = null;
    });
    var q = Quiz({'ok': false});
    try {
      q = await chapterQuiz(widget.state, chapter, teachLangOf(chapter, widget.state.store.series), appLang.value);
    } finally {
      if (mounted) {
        setState(() {
          _quiz = q;
          _loading = false;
        });
      }
    }
  }

  void _answer(int i) {
    if (_picked != null || _quiz == null) return;
    final ok = i == _quiz!.right;
    widget.state.store.record(_chapter!, ok);
    setState(() {
      _picked = i;
      _total++;
      if (ok) _right++;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    // The student's series and subject, chapter names as the syllabus writes them.
    final series = widget.state.store.series;
    final subjects = subjectsFor(series);
    final subject = subjects.contains(_subject) ? _subject! : subjects.first;
    // One entry per chapter (several chapters can share a family of questions).
    final list = chaptersFor(series, subject);
    final chapters = <String, String>{for (final c in list) c.id: chapterName(c, series)};
    final family = <String, String>{for (final c in list) c.id: c.quiz};
    final q = _quiz;
    return ListView(padding: const EdgeInsets.all(16), children: [
      Row(children: [
        Text(tr('tab.quiz'), style: tt.headlineSmall!.copyWith(fontWeight: FontWeight.w800)),
        const Spacer(),
        if (_total > 0) Chip(label: Text('${tr('quiz.score')} $_right/$_total')),
      ]),
      // Maths and physics: generated and checked by the engine; the other subjects: the
      // textbook's questions (genetics aside, natural sciences are written questions too).
      Text(tr(['math', 'pc'].contains(subject) ? 'quiz.new' : 'quiz.book'), style: tt.bodySmall),
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 4, children: [
        for (final sub in subjects)
          ChoiceChip(
            showCheckmark: false,
            label: Text(tr('subject.$sub')),
            selected: sub == subject,
            onSelected: (_) => setState(() {
              _subject = sub;
              _chapter = null;
              _shown = null;
              _quiz = null;
            }),
          ),
      ]),
      const SizedBox(height: 12),
      DropdownButtonFormField<String>(
        key: ValueKey('$series/$subject'),
        initialValue: chapters.containsKey(_shown) ? _shown : null,
        isExpanded: true,
        decoration: InputDecoration(labelText: tr('quiz.pick'), border: const OutlineInputBorder()),
        items: [for (final e in chapters.entries) DropdownMenuItem(value: e.key, child: Text(e.value))],
        onChanged: (v) {
          if (v == null) return;
          _shown = v;
          _start(family[v]!);
        },
      ),
      const SizedBox(height: 16),
      if (_loading) const Center(child: Padding(padding: EdgeInsets.all(24), child: CircularProgressIndicator())),
      if (!_loading && q != null && q.ok) ...[
        Card(
          elevation: 0,
          color: cs.surfaceContainerLow,
          child: Padding(padding: const EdgeInsets.all(16), child: MathText(q.question, style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700))),
        ),
        const SizedBox(height: 8),
        for (var i = 0; i < q.choices.length; i++)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: ChoiceTile(
              text: q.choices[i],
              state: _picked == null ? null : (i == q.right ? true : (i == _picked ? false : null)),
              onTap: () => _answer(i),
            ),
          ),
        if (_picked != null) ...[
          const SizedBox(height: 8),
          Text(tr(_picked == q.right ? 'quiz.right' : 'quiz.wrong'), style: tt.titleSmall!.copyWith(color: _picked == q.right ? const Color(0xFF1B8A4B) : cs.error)),
          const SizedBox(height: 8),
          WorkedCard(question: q.question, steps: q.steps, answer: q.answer, verified: q.verified, book: q.fromBook),
          const SizedBox(height: 12),
          FilledButton.icon(onPressed: () => _start(_chapter!), icon: const Icon(Icons.arrow_forward), label: Text(tr('quiz.next'))),
        ],
      ],
      if (!_loading && q != null && !q.ok) Text(tr('not_understood')),
    ]);
  }
}
