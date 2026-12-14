import 'package:flutter/material.dart';

import '../curriculum.dart';
import '../engine.dart';
import '../inputs.dart';
import 'handwriting.dart';
import '../l10n.dart';
import '../main.dart';
import '../curve.dart';
import '../topics.dart';
import '../widgets.dart';
import '../dialogue.dart';
import 'lesson.dart';

class _Msg {
  _Msg.user(this.text) : answer = null, lang = null, lesson = null, say = null, quiz = null;
  _Msg.bot(this.answer, this.lang) : text = null, lesson = null, say = null, quiz = null;
  _Msg.teach(this.lesson, this.lang) : text = null, answer = null, say = null, quiz = null;
  _Msg.say(this.say, this.lang) : text = null, answer = null, lesson = null, quiz = null;
  _Msg.quiz(this.quiz, this.lang) : text = null, answer = null, lesson = null, say = null;
  final String? text;
  final Answer? answer;
  final (String, Lesson)? lesson;

  /// A short reply from the tutor (greeting, check of the student's answer…).
  final String? say;

  /// An exercise asked in the chat.
  final Quiz? quiz;
  String? lang;
}

class TutorScreen extends StatefulWidget {
  const TutorScreen({super.key, required this.state});
  final AppState state;

  @override
  State<TutorScreen> createState() => _TutorScreenState();
}

class _TutorScreenState extends State<TutorScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _msgs = <_Msg>[];
  bool _busy = false;

  /// The last question answered and its answer: what follow-ups refer to.
  String? _lastQ;
  Answer? _lastA;

  @override
  void initState() {
    super.initState();
    widget.state.ask.addListener(_fromSyllabus);
  }

  @override
  void dispose() {
    widget.state.ask.removeListener(_fromSyllabus);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _fromSyllabus() {
    final q = widget.state.ask.value;
    if (q != null) {
      widget.state.ask.value = null;
      _send(q);
    }
  }

  Future<void> _send([String? text]) async {
    final q = (text ?? _input.text).trim();
    if (q.isEmpty || _busy) return;
    _input.clear();
    setState(() {
      _msgs.add(_Msg.user(q));
      _busy = true;
    });
    _toEnd();
    final lang = questionLang(q, appLang.value);
    try {
      // A follow-up on the last answer: "pourquoi ?", "un autre", "j'ai trouvé …", "et si …".
      // "Explain me…": teach the lesson instead of solving.
      final asked = lessonAsked(q);
      if (await _followUp(q, lang) || (asked != null && await _teach(asked, lang))) {
        if (!mounted) return;
        setState(() => _busy = false);
        _toEnd();
        return;
      }
      final a = await widget.state.engine.ask(q, lang);
      if (!mounted) return;
      _answered(q, a, lang);
    } catch (_) {
      // An unexpected engine reply: say "not understood" rather than freeze the chat.
      if (mounted) _answered(q, Answer({'ok': false, 'error': 'internal'}), lang);
    }
  }

  void _answered(String q, Answer a, String lang) {
    setState(() {
      _msgs.add(_Msg.bot(a, lang));
      _busy = false;
      if (a.ok) {
        _lastQ = q;
        _lastA = a;
      }
    });
    _toEnd();
  }

  void _say(String key, String lang, [String extra = '']) => setState(() => _msgs.add(_Msg.say('${tr(key, lang)}$extra', lang)));

  Future<bool> _teach((String, String) asked, String lang) async {
    final all = await loadLessons();
    final l = all[asked.$1]?.where((x) => x.id == asked.$2).firstOrNull;
    if (l == null) return false;
    setState(() => _msgs.add(_Msg.teach((asked.$1, l), lang)));
    return true;
  }

  Future<bool> _followUp(String q, String lang) async {
    final e = widget.state.engine;
    final last = _lastA;
    switch (followUp(q, hasContext: last != null)) {
      case Follow.none:
        return false;
      case Follow.hello:
        _say('fu.hello', lang);
      case Follow.thanks:
        _say('fu.thanks', lang);
      case Follow.why:
        final asked = lessonAsked(_lastQ ?? '', force: true);
        if (asked == null || !await _teach(asked, lang)) _say('fu.why_none', lang);
      case Follow.another:
        final v = await e.quizOn(last!.call, widget.state.store.seed, lang);
        if (!v.ok) return false;
        _answered(_lastQ!, Answer({'ok': true, 'call': last.call, 'question': v.question, 'steps': v.steps, 'answer': v.answer, 'verified': true}), lang);
      case Follow.exercise:
        final v = await e.quizOn(last!.call, widget.state.store.seed, lang);
        if (!v.ok) return false;
        setState(() => _msgs.add(_Msg.quiz(v, lang)));
      case Follow.check:
        await _check(studentAnswer(q), last!, lang);
      case Follow.whatIf:
        final call = last!.call;
        Answer a;
        if (call.startsWith('physex') || call == 'phys') {
          // Same exercise, the new value replaces the old one.
          a = await e.ask('${_lastQ!} ${q.replaceFirst(RegExp(r'^\S+\s+\S+\s*'), '')}', lang);
        } else {
          final cmd = whatIfCommand(call, q);
          if (cmd == null) return false;
          a = await e.run(cmd, lang);
        }
        _answered(_lastQ!, a, lang);
        return true;
    }
    return true;
  }

  /// Compares the student's result with the verified answer, and names the classic slip.
  Future<void> _check(String mine, Answer last, String lang) async {
    final right = last.answer;
    if (right.contains('≈')) {
      final (r, m) = (numberIn(rhs(right)), numberIn(mine));
      if (r == null || m == null) return _say('chk.how', lang);
      if (sameValue(m, r)) return _say('chk.right', lang);
      final why = slip(m, r);
      return _say('chk.wrong', lang, why == null ? '' : '\n${tr('chk.$why', lang)}');
    }
    final r = engineExpr(rhs(right)).replaceAll(RegExp(r'\s*\+\s*[Ck]\s*$'), '');
    final m = engineExpr(rhs(mine)).replaceAll(RegExp(r'\s*\+\s*[Ck]\s*$'), '');
    if (m.isEmpty) return _say('chk.how', lang);
    if (r.contains('{') || r.contains(';')) {
      // Sets of values: compare them numerically, in any order.
      Future<List<double>> vals(String s) async {
        final out = <double>[];
        for (final p in s.replaceAll(RegExp(r'[{}S=]'), '').split(RegExp(r'[;,]'))) {
          if (p.trim().isEmpty) continue;
          final y = (await widget.state.engine.plot(p.trim(), 0, 1)).firstOrNull?.$2;
          if (y == null) return [];
          out.add(y);
        }
        return out..sort();
      }
      final (a, b) = (await vals(r), await vals(m));
      if (b.isEmpty) return _say('chk.how', lang);
      final same = a.length == b.length && [for (var i = 0; i < a.length; i++) (a[i] - b[i]).abs() < 1e-6].every((x) => x);
      return _say(same ? 'chk.right' : 'chk.wrong', lang);
    }
    final pts = await widget.state.engine.plot('($m) - ($r)', 0.3, 3.0);
    final ys = [for (final p in pts) if (p.$2 != null) p.$2!];
    if (ys.length < 20) return _say('chk.how', lang);
    _say(ys.every((y) => y.abs() < 1e-6) ? 'chk.right' : 'chk.wrong', lang);
  }

  void _toEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 400,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  bool _listening = false;

  void _setInput(String text) {
    _input.value = TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }

  void _note(String key) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(tr(key)), duration: Duration(seconds: tr(key).length > 120 ? 10 : 4)));
  }

  /// Photo, image or PDF → text in the field, to check before sending.
  Future<void> _attach() async {
    final choice = await showModalBottomSheet<String>(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: Text(tr('in.camera')),
              subtitle: Text(tr('in.ocr_note')),
              onTap: () => Navigator.pop(ctx, 'camera'),
            ),
            ListTile(
              leading: const Icon(Icons.image),
              title: Text(tr('in.gallery')),
              onTap: () => Navigator.pop(ctx, 'gallery'),
            ),
            ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: Text(tr('in.pdf')),
              onTap: () => Navigator.pop(ctx, 'pdf'),
            ),
            ListTile(
              leading: const Icon(Icons.draw_outlined),
              title: Text(tr('hw.title')),
              subtitle: Text(tr('hw.note')),
              onTap: () => Navigator.pop(ctx, 'hand'),
            ),
          ],
        ),
      ),
    );
    if (choice == null) return;
    if (choice == 'hand') {
      if (!mounted) return;
      final t = await writeByHand(context);
      if (t != null && t.isNotEmpty) _setInput(t);
      return;
    }
    try {
      if (choice == 'pdf') {
        final ex = await exercisesFromPdf();
        if (ex == null) return;
        if (ex.isEmpty) return _note('in.pdf_none');
        if (!mounted) return;
        final picked = await showModalBottomSheet<String>(
          context: context,
          isScrollControlled: true,
          builder: (ctx) => DraggableScrollableSheet(
            expand: false,
            builder: (ctx, sc) => ListView(
              controller: sc,
              children: [
                Padding(
                  padding: const EdgeInsets.all(16),
                  child: Text(
                    tr('in.pdf_pick'),
                    style: Theme.of(ctx).textTheme.titleMedium,
                  ),
                ),
                for (final e in ex)
                  ListTile(
                    leading: const Icon(Icons.functions),
                    title: Text(
                      e,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      textDirection: textDir(e),
                    ),
                    onTap: () => Navigator.pop(ctx, e),
                  ),
              ],
            ),
          ),
        );
        if (picked != null) _setInput(picked);
      } else {
        final t = await textFromPhoto(camera: choice == 'camera');
        if (t == null) return;
        if (t.isEmpty) return _note('in.ocr_none');
        _setInput(t);
        _note('in.check');
      }
    } catch (_) {
      _note('in.unavailable');
    }
  }

  Future<void> _voice() async {
    if (_listening) {
      await stopListening();
      return;
    }
    setState(() => _listening = true);
    try {
      final t = await listen(appLang.value, (partial) => _setInput(partial));
      if (t == null && dictationError == 'pack') {
        // No offline pack for this language: the phone's own dictation (online).
        final s = await systemDictation(appLang.value);
        if (s != null) {
          _setInput(s);
        } else {
          _note('in.voice_pack');
        }
      } else if (t == null) {
        _note('in.voice_none');
      }
    } catch (_) {
      _note('in.unavailable');
    }
    if (mounted) setState(() => _listening = false);
  }

  void _insert(String s) {
    final v = _input.value;
    final at = v.selection.isValid ? v.selection.start : v.text.length;
    final end = v.selection.isValid ? v.selection.end : v.text.length;
    _input.value = TextEditingValue(
      text: v.text.replaceRange(at, end, s),
      selection: TextSelection.collapsed(offset: at + s.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final sr = widget.state.store.series;
    final math = chaptersFor(sr, 'math');
    final examples = [
      for (final c in math.take(3)) c.examplesIn(appLang.value).first,
      // Lettres originales: the inheritance and measures chapters first.
      if (sr == 'LO') for (final c in math.where((c) => c.id == 'heritage' || c.id == 'measures')) c.examplesIn(appLang.value).first,
      if (subjectsFor(sr).contains('pc')) for (final c in [physicsChemistry[2], physicsChemistry[13]]) c.examplesIn(appLang.value).first,
      if (subjectsFor(sr).contains('sn')) naturalSciences[1].examplesIn(appLang.value).first,
    ];
    return Column(
      children: [
        _Header(offline: true),
        Expanded(
          child: ListView(
            controller: _scroll,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            children: [
              if (_msgs.isEmpty) ...[
                Card(
                  elevation: 0,
                  color: cs.secondaryContainer.withValues(alpha: 0.5),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      tr('ask.welcome'),
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  tr('ask.examples'),
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final e in examples)
                      ActionChip(
                        label: Text(
                          isolateMath(e),
                          overflow: TextOverflow.ellipsis,
                        ),
                        onPressed: () => _send(e),
                      ),
                  ],
                ),
              ],
              for (final m in _msgs)
                if (m.text != null)
                  _UserBubble(m.text!)
                else if (m.say != null)
                  _SayBubble(m.say!)
                else if (m.quiz != null)
                  _ChatQuiz(quiz: m.quiz!, lang: m.lang ?? appLang.value)
                else if (m.lesson != null)
                  _Teach(
                    state: widget.state,
                    chapter: m.lesson!.$1,
                    lesson: m.lesson!.$2,
                    lang: m.lang ?? appLang.value,
                  )
                else
                  _BotAnswer(m.answer!, m.lang, widget.state.engine),
              if (!_busy && _msgs.isNotEmpty && _msgs.last.answer != null && _lastA != null && identical(_msgs.last.answer, _lastA))
                Wrap(spacing: 8, runSpacing: 4, children: [
                  for (final (key, icon) in [('fu.why', Icons.help_outline), ('fu.another', Icons.refresh), ('fu.exercise', Icons.edit_outlined), ('fu.check', Icons.fact_check_outlined)])
                    ActionChip(
                      avatar: Icon(icon, size: 18),
                      label: Text(tr(key)),
                      onPressed: () {
                        if (key == 'fu.check') {
                          _input.text = tr('fu.check_prefix');
                          _input.selection = TextSelection.collapsed(offset: _input.text.length);
                        } else {
                          _send(tr(key));
                        }
                      },
                    ),
                ]),
              if (_busy)
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Center(child: CircularProgressIndicator()),
                ),
            ],
          ),
        ),
        _MathKeys(onKey: _insert),
        Padding(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 10),
          child: Row(
            children: [
              IconButton(
                tooltip: tr('in.attach'),
                onPressed: _busy ? null : _attach,
                icon: const Icon(Icons.add_circle_outline),
              ),
              Expanded(
                child: ListenableBuilder(
                  listenable: _input,
                  builder: (context, _) => TextField(
                    controller: _input,
                    textDirection: _input.text.isEmpty
                        ? null
                        : textDir(_input.text),
                    minLines: 1,
                    maxLines: 4,
                    keyboardType: TextInputType.text,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: InputDecoration(
                      hintText: tr('ask.hint'),
                      filled: true,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 12,
                      ),
                    ),
                  ),
                ),
              ),
              IconButton(
                tooltip: tr('in.voice'),
                onPressed: _busy ? null : _voice,
                icon: Icon(
                  _listening ? Icons.stop_circle : Icons.mic_none,
                  color: _listening
                      ? Theme.of(context).colorScheme.error
                      : null,
                ),
              ),
              IconButton.filled(
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.arrow_upward),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.offline});
  final bool offline;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
      child: Row(
        children: [
          Icon(Icons.school_rounded, color: cs.primary),
          const SizedBox(width: 8),
          Text(
            'MajorBacAI',
            style: Theme.of(
              context,
            ).textTheme.titleLarge!.copyWith(fontWeight: FontWeight.w800),
          ),
          const Spacer(),
          Chip(
            avatar: Icon(
              Icons.airplanemode_active,
              size: 16,
              color: cs.primary,
            ),
            label: Text(tr('offline')),
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

class _UserBubble extends StatelessWidget {
  const _UserBubble(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        margin: const EdgeInsets.only(top: 12, bottom: 8, left: 40),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Text(
          isolateMath(text),
          textDirection: textDir(text),
          style: TextStyle(color: cs.onPrimary, fontSize: 15),
        ),
      ),
    );
  }
}

class _BotAnswer extends StatelessWidget {
  const _BotAnswer(this.a, this.lang, this.engine);
  final Answer a;
  final String? lang;
  final Engine engine;

  /// What to draw for this answer: the studied function, and the tangent line if asked.
  List<String> get _curves {
    final c = a.call;
    for (final p in ['study ', 'derive ', 'limit ']) {
      if (c.startsWith(p)) return [c.substring(p.length).split(' at ').first];
    }
    if (c.startsWith('tangent ')) {
      final f = c.substring(8).split(' at ').first;
      final line = a.answer.startsWith('y = ') ? a.answer.substring(4) : null;
      return [f, ?line];
    }
    return const [];
  }

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    if (!a.ok) {
      return Card(
        elevation: 0,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Text(tr('not_understood', lang), style: tt.bodyMedium),
        ),
      );
    }
    // The card reads in its own language's direction (French in an Arabic interface: LTR).
    final dir = rtlLang(lang ?? appLang.value)
        ? TextDirection.rtl
        : TextDirection.ltr;
    return Directionality(
      textDirection: dir,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(bottom: 4, top: 2),
            child: Text(
              // The card below restates the exercise in the student's language: that is what
              // was understood (the engine command, "gcd 7 5", means nothing to a student).
              tr('understood', lang),
              style: tt.labelSmall!.copyWith(
                color: Theme.of(context).colorScheme.outline,
              ),
            ),
          ),
          WorkedCard(
            question: a.question,
            steps: a.steps,
            answer: a.answer,
            verified: a.verified,
            lang: lang,
          ),
          if (_curves.isNotEmpty) CurveView(engine: engine, functions: _curves),
        ],
      ),
    );
  }
}

/// A row of keys students lack on a phone keyboard.
class _MathKeys extends StatelessWidget {
  const _MathKeys({required this.onKey});
  final void Function(String) onKey;

  static const keys = [
    '²',
    '^',
    '√(',
    'ln(',
    'e^(',
    'π',
    '∞',
    '(',
    ')',
    '/',
    'ℂ',
    '≡',
    '[',
    ']',
    ';',
  ];

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 8),
          children: [
            for (final k in keys)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 3),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(40, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                  ),
                  onPressed: () => onKey(k),
                  child: Text(k, style: const TextStyle(fontSize: 16)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// The lesson shown in the chat, with a button to follow it step by step.
class _Teach extends StatelessWidget {
  const _Teach({
    required this.state,
    required this.chapter,
    required this.lesson,
    required this.lang,
  });
  final AppState state;
  final String chapter;
  final Lesson lesson;
  final String lang;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final ch = [
      ...allMath,
      ...physicsChemistry,
      ...naturalSciences,
      ...humanities,
    ].firstWhere((c) => c.id == chapter, orElse: () => seriesC.first);
    return Directionality(
      textDirection: rtlLang(lang) ? TextDirection.rtl : TextDirection.ltr,
      child: Card(
        elevation: 0,
        color: cs.surfaceContainerLow,
        margin: const EdgeInsets.only(top: 8),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.menu_book_outlined, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      lesson.title(lang),
                      style: tt.titleMedium!.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  SpeakButton(text: lesson.explain(lang), lang: lang),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isolateMath(lesson.explain(lang)),
                style: tt.bodyLarge!.copyWith(height: 1.5),
              ),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => LessonScreen(
                      state: state,
                      chapterId: chapter,
                      quizId: ch.quiz,
                      chapterName: chapterName(ch, state.store.series),
                      startLesson: lesson.id,
                    ),
                  ),
                ),
                icon: const Icon(Icons.school),
                label: Text(tr('lesson.guided', lang)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


class _SayBubble extends StatelessWidget {
  const _SayBubble(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Align(
      alignment: AlignmentDirectional.centerStart,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 520),
        decoration: BoxDecoration(color: cs.secondaryContainer.withValues(alpha: 0.6), borderRadius: BorderRadius.circular(18)),
        child: Text(isolateMath(text), textDirection: textDir(text), style: Theme.of(context).textTheme.bodyLarge),
      ),
    );
  }
}

/// An exercise asked in the chat: choose, then see whether it was right and the solution.
class _ChatQuiz extends StatefulWidget {
  const _ChatQuiz({required this.quiz, required this.lang});
  final Quiz quiz;
  final String lang;

  @override
  State<_ChatQuiz> createState() => _ChatQuizState();
}

class _ChatQuizState extends State<_ChatQuiz> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final q = widget.quiz;
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Directionality(
      textDirection: rtlLang(widget.lang) ? TextDirection.rtl : TextDirection.ltr,
      child: Card(
        elevation: 0,
        color: cs.surfaceContainerLow,
        margin: const EdgeInsets.symmetric(vertical: 6),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Text(tr('lesson.exercise', widget.lang), style: tt.labelLarge!.copyWith(color: cs.primary)),
            const SizedBox(height: 6),
            MathText(q.question, style: tt.titleMedium),
            for (var k = 0; k < q.choices.length; k++)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: ChoiceTile(
                  text: q.choices[k],
                  state: _picked == null ? null : (k == q.right ? true : (k == _picked ? false : null)),
                  onTap: () => _picked == null ? setState(() => _picked = k) : null,
                ),
              ),
            if (_picked != null) ...[
              const SizedBox(height: 10),
              Text(tr(_picked == q.right ? 'quiz.right' : 'quiz.wrong', widget.lang), style: tt.titleSmall!.copyWith(color: _picked == q.right ? const Color(0xFF1B8A4B) : cs.error)),
              if (_picked != q.right && q.steps.isNotEmpty) WorkedCard(question: q.question, steps: q.steps, answer: q.answer, verified: q.verified, book: q.fromBook, lang: widget.lang),
            ],
          ]),
        ),
      ),
    );
  }
}
