// Bac blanc: a timed paper of one subject (10 questions × 2 points), marked out of 20, then
// the result per chapter, the corrections and the chapters to work on.

import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';

import '../curriculum.dart';
import '../engine.dart';
import '../l10n.dart';
import '../main.dart';
import '../widgets.dart';
import 'lesson.dart';

class ExamScreen extends StatefulWidget {
  const ExamScreen({super.key, required this.state, required this.subject});
  final AppState state;
  final String subject;

  static const questions = 10;
  static const minutes = 45;

  @override
  State<ExamScreen> createState() => _ExamScreenState();
}

class _ExamScreenState extends State<ExamScreen> {
  final _paper = <(Chapter, Quiz)>[];
  final _picked = <int, int>{};
  int _at = 0;
  bool _done = false;
  late Duration _left = const Duration(minutes: ExamScreen.minutes);
  Timer? _timer;

  String get _lang => appLang.value;

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  /// One question per chapter, chapters in random order (again from the start if the
  /// subject has fewer than 10), each in the subject's language with its correction in the
  /// student's.
  Future<void> _build() async {
    final s = widget.state;
    final chapters = [...chaptersFor(s.store.series, widget.subject)]..shuffle(Random(s.store.seed));
    var k = 0, misses = 0;
    // A subject with few written questions (tafsir has 8) gives a shorter paper: stop once
    // two rounds of the chapters bring nothing new.
    while (_paper.length < ExamScreen.questions && k < ExamScreen.questions * 6 && misses < 2 * chapters.length) {
      final c = chapters[k % chapters.length];
      k++;
      misses++;
      final q = await chapterQuiz(s, c.quiz, teachLangOf(c.quiz, s.store.series), _lang);
      if (!mounted) return;
      if (q.ok && q.choices.length >= 2 && !_paper.any((p) => p.$2.question == q.question)) {
        misses = 0;
        setState(() => _paper.add((c, q)));
      }
    }
    if (!mounted) return;
    setState(() {}); // the paper is ready even if shorter than 10
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted || _done) return;
      setState(() => _left -= const Duration(seconds: 1));
      if (_left <= Duration.zero) _finish();
    });
  }

  void _finish() {
    if (_done) return;
    _timer?.cancel();
    final s = widget.state.store;
    for (var i = 0; i < _paper.length; i++) {
      s.record(_paper[i].$1.quiz, _picked[i] == _paper[i].$2.right);
    }
    s.examDone(widget.subject, _score);
    setState(() => _done = true);
  }

  /// "2", "2,5": the points of one question on a paper out of 20.
  String _points(double p) => (p == p.roundToDouble() ? p.toStringAsFixed(0) : p.toStringAsFixed(1)).replaceAll('.', _lang == 'en' ? '.' : ',');

  double get _score {
    if (_paper.isEmpty) return 0;
    var right = 0;
    for (var i = 0; i < _paper.length; i++) {
      if (_picked[i] == _paper[i].$2.right) right++;
    }
    return 20 * right / _paper.length;
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final title = '${tr('exam.title')} · ${tr('subject.${widget.subject}')}';
    if (_paper.length < ExamScreen.questions && _timer == null) {
      return Scaffold(
        appBar: AppBar(title: Text(title)),
        body: Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text('${tr('exam.preparing')} ${_paper.length}/${ExamScreen.questions}'),
          ]),
        ),
      );
    }
    if (_paper.isEmpty) {
      return Scaffold(appBar: AppBar(title: Text(title)), body: Center(child: Text(tr('not_understood'))));
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (!_done)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(
                child: Text(
                  '${_left.inMinutes}:${(_left.inSeconds % 60).toString().padLeft(2, '0')}',
                  style: tt.titleMedium!.copyWith(color: _left.inMinutes < 5 ? cs.error : null, fontFeatures: const [FontFeature.tabularFigures()]),
                ),
              ),
            ),
        ],
      ),
      body: _done ? _results(context) : _question(context),
    );
  }

  Widget _question(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final (c, q) = _paper[_at];
    return ListView(padding: const EdgeInsets.all(16), children: [
      // Which questions are answered.
      Wrap(spacing: 6, runSpacing: 6, children: [
        for (var i = 0; i < _paper.length; i++)
          ChoiceChip(
            showCheckmark: false,
            label: Text('${i + 1}'),
            selected: i == _at,
            avatar: _picked.containsKey(i) ? const Icon(Icons.check, size: 16) : null,
            onSelected: (_) => setState(() => _at = i),
          ),
      ]),
      const SizedBox(height: 16),
      Text('${tr('exam.question')} ${_at + 1}/${_paper.length} · ${chapterName(c, widget.state.store.series)} · ${_points(20 / _paper.length)} pts', style: tt.labelLarge!.copyWith(color: cs.primary)),
      const SizedBox(height: 8),
      Card(elevation: 0, color: cs.surfaceContainerLow, child: Padding(padding: const EdgeInsets.all(16), child: MathText(q.question, style: tt.titleMedium))),
      for (var k = 0; k < q.choices.length; k++)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: _ExamChoice(text: q.choices[k], selected: _picked[_at] == k, onTap: () => setState(() => _picked[_at] = k)),
        ),
      const SizedBox(height: 16),
      Row(children: [
        if (_at > 0) OutlinedButton.icon(onPressed: () => setState(() => _at--), icon: const Icon(Icons.arrow_back), label: Text(tr('exam.prev'))),
        const Spacer(),
        if (_at + 1 < _paper.length)
          FilledButton.icon(onPressed: () => setState(() => _at++), icon: const Icon(Icons.arrow_forward), label: Text(tr('exam.next')))
        else
          FilledButton.icon(onPressed: _confirmFinish, icon: const Icon(Icons.flag), label: Text(tr('exam.submit'))),
      ]),
    ]);
  }

  void _confirmFinish() {
    final missing = _paper.length - _picked.length;
    if (missing == 0) return _finish();
    showModalBottomSheet<void>(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text('${tr('exam.missing')} $missing', style: Theme.of(ctx).textTheme.titleMedium),
          const SizedBox(height: 16),
          FilledButton(onPressed: () {
            Navigator.pop(ctx);
            _finish();
          }, child: Text(tr('exam.submit'))),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(tr('exam.back'))),
        ]),
      ),
    );
  }

  Widget _results(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final score = _score;
    // Per chapter: right / asked.
    final per = <String, (Chapter, int, int)>{};
    for (var i = 0; i < _paper.length; i++) {
      final c = _paper[i].$1;
      final ok = _picked[i] == _paper[i].$2.right;
      final p = per[c.id];
      per[c.id] = (c, (p?.$2 ?? 0) + (ok ? 1 : 0), (p?.$3 ?? 0) + 1);
    }
    final weak = per.values.where((p) => p.$2 < p.$3).toList();
    final color = score >= 14 ? const Color(0xFF1B8A4B) : (score >= 10 ? cs.secondary : cs.error);
    return ListView(padding: const EdgeInsets.all(16), children: [
      Card(
        elevation: 0,
        color: color.withValues(alpha: 0.12),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(children: [
            Text('${score.toStringAsFixed(score == score.roundToDouble() ? 0 : 1)}/20', style: tt.displaySmall!.copyWith(fontWeight: FontWeight.w800, color: color)),
            const SizedBox(height: 4),
            Text(tr(score >= 14 ? 'exam.great' : (score >= 10 ? 'exam.pass' : 'exam.work')), textAlign: TextAlign.center),
          ]),
        ),
      ),
      const SizedBox(height: 16),
      if (weak.isNotEmpty) ...[
        Text(tr('exam.to_work'), style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
        for (final (c, r, n) in weak)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.trending_up),
            title: Text(chapterName(c, widget.state.store.series)),
            subtitle: Text('$r/$n'),
            trailing: FilledButton.tonal(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                builder: (_) => LessonScreen(state: widget.state, chapterId: c.id, quizId: c.quiz, chapterName: chapterName(c, widget.state.store.series)),
              )),
              child: Text(tr('lesson.learn')),
            ),
          ),
        const SizedBox(height: 8),
      ],
      Text(tr('exam.corrections'), style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
      for (var i = 0; i < _paper.length; i++) ...[
        const SizedBox(height: 8),
        Row(children: [
          Icon(_picked[i] == _paper[i].$2.right ? Icons.check_circle : Icons.cancel, color: _picked[i] == _paper[i].$2.right ? const Color(0xFF1B8A4B) : cs.error),
          const SizedBox(width: 8),
          Expanded(child: Text('${tr('exam.question')} ${i + 1} · ${chapterName(_paper[i].$1, widget.state.store.series)}', style: tt.labelLarge)),
        ]),
        if (_picked[i] != _paper[i].$2.right)
          WorkedCard(question: _paper[i].$2.question, steps: _paper[i].$2.steps, answer: _paper[i].$2.answer, verified: _paper[i].$2.verified, book: _paper[i].$2.fromBook, lang: _lang),
      ],
      const SizedBox(height: 16),
      FilledButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.done), label: Text(tr('exam.close'))),
    ]);
  }
}

/// A choice in the exam: selected or not, no right/wrong shown before the end.
class _ExamChoice extends StatelessWidget {
  const _ExamChoice({required this.text, required this.selected, required this.onTap});
  final String text;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: selected ? cs.primaryContainer : cs.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: BorderSide(color: selected ? cs.primary : cs.outlineVariant, width: selected ? 2 : 1)),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Padding(padding: const EdgeInsets.all(14), child: MathText(text)),
      ),
    );
  }
}
