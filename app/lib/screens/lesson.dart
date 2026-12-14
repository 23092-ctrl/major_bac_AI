// A guided lesson: explanation → "did you understand?" → if not, a simpler explanation and
// worked examples → exercises (new numbers each time, checked by the engine) → next lesson.

import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../curriculum.dart';
import '../engine.dart';
import '../l10n.dart';
import '../main.dart';
import '../updates.dart';
import '../widgets.dart';
import 'video_lesson.dart';

class Lesson {
  Lesson(this.json);
  final Map<String, dynamic> json;
  String get id => json['id'] as String;
  String _t(String k, String lang) => ((json[k] as Map)[lang] ?? (json[k] as Map)[fallbackLang(lang)] ?? (json[k] as Map)['fr']) as String;
  String title(String l) => _t('title', l);
  String explain(String l) => _t('explain', l);
  String simpler(String l) => _t('simpler', l);
  List<String> get examples => (json['examples'] as List).cast<String>();
  /// Engine commands (`physquiz spring_T`, `derive …`) or multiple-choice questions (maps).
  List<dynamic> get exercises => json['exercises'] as List;
  /// Diagrams and graphs (SVG in assets/figures), each with a caption per language.
  List<(String, Map)> get figures => [for (final f in (json['figures'] as List? ?? const [])) ('assets/figures/${f['file']}', f['caption'] as Map)];
}

/// A lesson figure on a white card (it is drawn for a light background), with its caption.
class FigureCard extends StatelessWidget {
  const FigureCard({super.key, required this.asset, required this.caption});
  final String asset;
  final String caption;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: AspectRatio(aspectRatio: 3 / 2, child: SvgPicture.asset(asset, fit: BoxFit.contain)),
          ),
          const SizedBox(height: 8),
          Text(isolateMath(caption), textDirection: textDir(caption), style: tt.bodyMedium),
        ]),
      ),
    );
  }
}

/// A question in the teaching language [teach], its solution explained in [explain].
/// The same seed gives the same exercise in both languages; for the rare exercise whose
/// wrong choices differ, the next seed is tried, then the question stays in [teach].
Future<Quiz> bilingual(Future<Quiz> Function(String lang, int seed) make, String teach, String explain, int seed) async {
  final first = await make(teach, seed);
  if (explain == teach || !first.ok) return first;
  for (var k = 0; k < 3; k++) {
    final q = k == 0 ? first : await make(teach, seed + k);
    final e = await make(explain, seed + k);
    if (q.ok && e.ok && e.right == q.right && e.choices.length == q.choices.length) {
      return Quiz({...q.json, 'steps': e.steps, 'answer': e.answer});
    }
  }
  return first;
}

/// A multiple-choice question written in a lesson, choices shuffled.
Quiz mcqQuiz(Map<String, dynamic> e, String lang, int seed) {
  String pick(Map m) => (m[lang] ?? m[fallbackLang(lang)] ?? m['fr']) as String;
  final choices = ((e['choices'] as Map)[lang] ?? (e['choices'] as Map)[fallbackLang(lang)] ?? (e['choices'] as Map)['fr']) as List;
  final right = e['right'] as int;
  final order = List<int>.generate(choices.length, (i) => i)..shuffle(Random(seed));
  return Quiz({
    'ok': true,
    'question': pick(e['q'] as Map),
    'choices': [for (final i in order) choices[i] as String],
    'right': order.indexOf(right),
    'steps': <String>[],
    'answer': choices[right] as String,
    // Copied from the textbook, not computed: no "verified" badge.
    'verified': false,
    'source': 'book',
  });
}

/// One exercise of a lesson: from the engine (numbers varied) or written in the lesson.
Future<Quiz> exerciseQuiz(AppState s, dynamic e, String teach, int seed, [String? explain]) =>
    bilingual((l, sd) async => e is Map<String, dynamic> ? mcqQuiz(e, l, sd) : s.engine.quizOn(e as String, sd, l), teach, explain ?? teach, seed);

/// A quiz for a chapter family: `lesson:<chapter>` draws from the chapter's lessons, anything
/// else is an engine family (`derivatives`, `phys.oscillators`, `genetics`).
Future<Quiz> chapterQuiz(AppState s, String family, String teach, [String? explain]) async {
  final seed = s.store.seed;
  // A chapter with several kinds of questions ("limits|derivatives"): one each time, in turn.
  if (family.contains('|')) {
    final kinds = family.split('|');
    return chapterQuiz(s, kinds[seed % kinds.length], teach, explain);
  }
  if (family.startsWith('lesson:')) {
    final ls = (await loadLessons())[family.substring(7)] ?? [];
    final all = [for (final l in ls) ...l.exercises];
    if (all.isEmpty) return Quiz({'ok': false});
    // A draw, not seed % length: the seed moves by the number of chapters between two
    // visits, so with an even count half of the exercises would never come up.
    return exerciseQuiz(s, all[Random(seed).nextInt(all.length)], teach, seed, explain);
  }
  return bilingual((l, sd) => s.engine.quiz(family, sd, l), teach, explain ?? teach, seed);
}

Map<String, List<Lesson>>? _cache;

/// The lessons: the copy shipped with the app, or a newer one downloaded (see updates.dart).
Future<Map<String, List<Lesson>>> loadLessons() async {
  if (_cache != null) return _cache!;
  var raw = jsonDecode(await rootBundle.loadString('assets/lessons.json')) as Map<String, dynamic>;
  final upd = await downloadedLessons();
  if (upd != null && lessonsVersion(upd) > lessonsVersion(raw)) raw = upd;
  _cache = {
    for (final e in raw.entries)
      if (!e.key.startsWith('_')) e.key: (e.value as List).map((x) => Lesson(x as Map<String, dynamic>)).toList(),
  };
  return _cache!;
}

/// Forget the loaded lessons (after an update).
void reloadLessons() => _cache = null;

enum _Stage { explain, simpler, example, exercise, done }

class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.state, required this.chapterId, required this.quizId, required this.chapterName, this.startLesson});
  final AppState state;
  final String chapterId, quizId, chapterName;

  /// Open this lesson of the chapter directly.
  final String? startLesson;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  List<Lesson> _lessons = [];
  int _i = 0;
  _Stage _stage = _Stage.explain;
  int _exampleIdx = 0;
  Answer? _example;
  Quiz? _quiz;
  int? _picked;
  int _exDone = 0, _exRight = 0;
  int? _exStart;
  bool _loading = false;
  static const _exercisesPerLesson = 3;

  /// The student's language: explanations and solution steps.
  String get _lang => appLang.value;

  /// The subject's teaching language: the course, the examples and the exercises.
  String get _teach => teachLangOf(widget.chapterId, widget.state.store.series);
  Lesson get _l => _lessons[_i];

  @override
  void initState() {
    super.initState();
    loadLessons().then((m) => setState(() {
          _lessons = m[widget.chapterId] ?? [];
          final k = _lessons.indexWhere((l) => l.id == widget.startLesson);
          if (k > 0) _i = k;
        }));
  }

  Future<void> _showExample() async {
    // Lessons without computation (history, philosophy…) have no worked example: straight
    // to the questions.
    if (_l.examples.isEmpty) return _nextExercise();
    setState(() {
      _stage = _Stage.example;
      _loading = true;
    });
    final cmd = _l.examples[_exampleIdx % _l.examples.length];
    var a = Answer({'ok': false});
    try {
      a = await widget.state.engine.run(cmd, _lang);
      if (_teach != _lang) {
        // The exercise as set in class, its solution explained in the student's language.
        final t = await widget.state.engine.run(cmd, _teach);
        if (t.ok && a.ok) a = Answer({...a.json, 'question': t.question});
      }
    } finally {
      if (mounted) {
        setState(() {
          _example = a;
          _loading = false;
        });
      }
    }
  }

  Future<void> _nextExercise() async {
    setState(() {
      _stage = _Stage.exercise;
      _loading = true;
      _picked = null;
    });
    // The rotation starts at a fixed point per lesson visit: Store.seed changes on every read.
    _exStart ??= widget.state.store.seed;
    final cmd = _l.exercises[(_exDone + _exStart!) % _l.exercises.length];
    var q = Quiz({'ok': false});
    try {
      q = await exerciseQuiz(widget.state, cmd, _teach, widget.state.store.seed, _lang);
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
    widget.state.store.record(widget.quizId, ok);
    setState(() {
      _picked = i;
      _exDone++;
      if (ok) _exRight++;
    });
  }

  void _finishLesson() {
    widget.state.store.lessonDone('${widget.chapterId}/${_l.id}');
    setState(() => _stage = _Stage.done);
  }

  void _nextLesson() {
    setState(() {
      _i++;
      _stage = _Stage.explain;
      _exampleIdx = 0;
      _exDone = 0;
      _exRight = 0;
      _example = null;
      _quiz = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: Text(widget.chapterName)),
      body: _lessons.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : ListView(padding: const EdgeInsets.all(16), children: [
              // Progress through the chapter's lessons.
              Row(children: [
                for (var k = 0; k < _lessons.length; k++)
                  Expanded(
                    child: Container(
                      height: 6,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: k < _i || (k == _i && _stage == _Stage.done) ? cs.primary : (k == _i ? cs.primary.withValues(alpha: 0.4) : cs.outlineVariant),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
              ]),
              const SizedBox(height: 16),
              Text('${tr('lesson')} ${_i + 1}/${_lessons.length}', style: tt.labelLarge!.copyWith(color: cs.primary)),
              Text(_l.title(_teach), style: tt.headlineSmall!.copyWith(fontWeight: FontWeight.w800), textDirection: textDir(_l.title(_teach))),
              if (_teach != _lang) Text(_l.title(_lang), style: tt.titleSmall, textDirection: textDir(_l.title(_lang))),
              const SizedBox(height: 12),
              ..._body(context),
            ]),
    );
  }

  List<Widget> _body(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    Widget explainCard(String text, {bool simpler = false, String? label}) => Card(
          elevation: 0,
          color: simpler ? cs.secondaryContainer.withValues(alpha: 0.5) : cs.surfaceContainerLow,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(simpler ? Icons.lightbulb_outline : Icons.menu_book_outlined, color: cs.primary),
                const SizedBox(width: 8),
                Expanded(child: Text(label ?? tr(simpler ? 'lesson.simpler' : 'lesson.course'), style: tt.labelLarge)),
                SpeakButton(text: text, lang: textDir(text) == TextDirection.rtl ? 'ar' : (text == _l.explain(_teach) ? _teach : _lang)),
              ]),
              const SizedBox(height: 8),
              Text(isolateMath(text), textDirection: textDir(text), style: tt.bodyLarge!.copyWith(height: 1.5)),
            ]),
          ),
        );
    switch (_stage) {
      case _Stage.explain:
        return [
          // The lesson as a video: read aloud, sentence by sentence, then a worked example.
          FilledButton.tonalIcon(
            onPressed: () async {
              final go = await playVideoLesson(context, state: widget.state, lesson: _l, chapter: widget.chapterName, lang: _teach, explainLang: _lang);
              if (go == true && mounted) _nextExercise();
            },
            icon: const Icon(Icons.smart_display_outlined),
            label: Text(tr('video.watch')),
          ),
          const SizedBox(height: 12),
          explainCard(_l.explain(_teach)),
          for (final (asset, caption) in _l.figures) ...[
            const SizedBox(height: 8),
            FigureCard(asset: asset, caption: (caption[_teach] ?? caption['fr']) as String),
          ],
          const SizedBox(height: 16),
          Text(tr('lesson.ask'), style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: _showExample, icon: const Icon(Icons.check), label: Text(tr('lesson.yes')))),
            const SizedBox(width: 8),
            Expanded(child: OutlinedButton.icon(onPressed: () => setState(() => _stage = _Stage.simpler), icon: const Icon(Icons.help_outline), label: Text(tr('lesson.no')))),
          ]),
        ];
      case _Stage.simpler:
        return [
          explainCard(_l.simpler(_lang), simpler: true),
          const SizedBox(height: 16),
          FilledButton.icon(onPressed: _showExample, icon: const Icon(Icons.play_arrow), label: Text(tr('lesson.see_example'))),
        ];
      case _Stage.example:
        return [
          Text(tr('lesson.example'), style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_loading || _example == null)
            const Center(child: CircularProgressIndicator())
          else
            WorkedCard(question: _example!.question, steps: _example!.steps, answer: _example!.answer, verified: _example!.verified, lang: _lang),
          const SizedBox(height: 16),
          Text(tr('lesson.ask'), style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Row(children: [
            Expanded(child: FilledButton.icon(onPressed: _nextExercise, icon: const Icon(Icons.edit), label: Text(tr('lesson.try')))),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: () {
                  _exampleIdx++;
                  _showExample();
                },
                icon: const Icon(Icons.refresh),
                label: Text(tr('lesson.another')),
              ),
            ),
          ]),
          TextButton(onPressed: () => setState(() => _stage = _Stage.simpler), child: Text(tr('lesson.explain_again'))),
        ];
      case _Stage.exercise:
        final q = _quiz;
        return [
          Text('${tr('lesson.exercise')} ${(_exDone + (_picked == null ? 1 : 0)).clamp(1, _exercisesPerLesson)}/$_exercisesPerLesson',
              style: tt.titleMedium!.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          if (_loading || q == null)
            const Center(child: CircularProgressIndicator())
          else if (!q.ok)
            Text(tr('not_understood'))
          else ...[
            Card(elevation: 0, color: cs.surfaceContainerLow, child: Padding(padding: const EdgeInsets.all(16), child: MathText(q.question, style: tt.titleMedium))),
            for (var k = 0; k < q.choices.length; k++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ChoiceTile(text: q.choices[k], state: _picked == null ? null : (k == q.right ? true : (k == _picked ? false : null)), onTap: () => _answer(k)),
              ),
            if (_picked != null) ...[
              const SizedBox(height: 12),
              Text(tr(_picked == q.right ? 'quiz.right' : 'quiz.wrong'), style: tt.titleSmall!.copyWith(color: _picked == q.right ? const Color(0xFF1B8A4B) : cs.error)),
              if (_picked != q.right) ...[
                const SizedBox(height: 8),
                WorkedCard(question: q.question, steps: q.steps, answer: q.answer, verified: q.verified, book: q.fromBook, lang: _lang),
              ],
              const SizedBox(height: 12),
              if (_exDone < _exercisesPerLesson)
                FilledButton.icon(onPressed: _nextExercise, icon: const Icon(Icons.arrow_forward), label: Text(tr('quiz.next')))
              else
                FilledButton.icon(onPressed: _finishLesson, icon: const Icon(Icons.flag), label: Text(tr('lesson.finish'))),
            ],
          ],
        ];
      case _Stage.done:
        final good = _exRight * 3 >= _exDone * 2;
        return [
          Card(
            elevation: 0,
            color: (good ? const Color(0xFF1B8A4B) : cs.secondary).withValues(alpha: 0.12),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Icon(good ? Icons.emoji_events : Icons.replay, size: 48, color: good ? const Color(0xFF1B8A4B) : cs.secondary),
                const SizedBox(height: 8),
                Text('$_exRight/$_exDone', style: tt.headlineMedium!.copyWith(fontWeight: FontWeight.w800)),
                Text(tr(good ? 'lesson.good' : 'lesson.review'), textAlign: TextAlign.center),
              ]),
            ),
          ),
          const SizedBox(height: 16),
          if (!good)
            OutlinedButton.icon(
              onPressed: () => setState(() {
                _stage = _Stage.simpler;
                _exDone = 0;
                _exRight = 0;
              }),
              icon: const Icon(Icons.replay),
              label: Text(tr('lesson.again')),
            ),
          const SizedBox(height: 8),
          if (_i + 1 < _lessons.length)
            FilledButton.icon(onPressed: _nextLesson, icon: const Icon(Icons.arrow_forward), label: Text(tr('lesson.next')))
          else
            FilledButton.icon(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.check), label: Text(tr('lesson.chapter_done'))),
        ];
    }
  }
}
