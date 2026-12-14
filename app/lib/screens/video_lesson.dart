// A lesson as a video, made on the phone and offline: the phone's voice reads the course
// sentence by sentence while the sentence is highlighted, then the simpler explanation,
// then a worked example whose steps appear one at a time. No video file: nothing to
// download, and every chapter works in every language.

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../l10n.dart';
import '../main.dart';
import '../tts.dart';
import 'lesson.dart';

/// Plays [lesson] in [lang]. Returns true when the student asks for the exercises.
/// The course is read in the subject's language [lang], the explanation and the worked example
/// in the student's [explainLang].
Future<bool?> playVideoLesson(BuildContext context, {required AppState state, required Lesson lesson, required String chapter, required String lang, String? explainLang}) =>
    Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => VideoLessonScreen(state: state, lesson: lesson, chapter: chapter, lang: lang, explainLang: explainLang ?? lang)));

/// One screen of the video: a title, sentences read one after the other, or example steps.
class _Slide {
  _Slide.title(this.heading, this.sub, this.lang) : kind = _Kind.title, lines = const [], asset = null;
  _Slide.text(this.heading, this.lines, this.lang) : kind = _Kind.text, sub = null, asset = null;
  _Slide.steps(this.heading, this.lines, this.lang) : kind = _Kind.steps, sub = null, asset = null;
  _Slide.figure(this.heading, this.asset, String caption, this.lang) : kind = _Kind.figure, lines = [caption], sub = null;
  final _Kind kind;
  final String? asset;
  final String lang;
  final String heading;
  final String? sub;
  final List<String> lines;
}

enum _Kind { title, text, steps, figure }

/// "Phrase un. Phrase deux ; trois" → sentences, keeping formulas whole.
List<String> sentences(String text) {
  final out = <String>[];
  // Lines first (headings, method steps), then sentences.
  final parts = text.split(RegExp(r'\n+|(?<=[.؟?!])\s+(?=[^\d\s])|(?<=[؛;])\s+'));
  for (final p in parts) {
    final s = p.trim();
    if (s.isEmpty) continue;
    // Very short pieces join the previous sentence.
    if (out.isNotEmpty && s.length < 25) {
      out[out.length - 1] = '${out.last} $s';
    } else {
      out.add(s);
    }
  }
  return out;
}

class VideoLessonScreen extends StatefulWidget {
  const VideoLessonScreen({super.key, required this.state, required this.lesson, required this.chapter, required this.lang, required this.explainLang});
  final AppState state;
  final Lesson lesson;
  final String chapter;
  final String lang;
  final String explainLang;

  @override
  State<VideoLessonScreen> createState() => _VideoLessonScreenState();
}

class _VideoLessonScreenState extends State<VideoLessonScreen> {
  final _slides = <_Slide>[];
  int _s = 0;
  int _line = -1;
  bool _playing = true;
  double _rate = 0.45;
  int _run = 0; // bumps when the student jumps, so an old reading stops driving the video
  final _keys = <int, GlobalKey>{}; // one per line of the current slide, to scroll to it

  @override
  void initState() {
    super.initState();
    _build();
  }

  @override
  void dispose() {
    _run++;
    hush();
    super.dispose();
  }

  Future<void> _build() async {
    final l = widget.lesson;
    final lang = widget.lang, ex = widget.explainLang;
    _slides
      ..add(_Slide.title(l.title(lang), widget.chapter, lang))
      ..add(_Slide.text(tr('lesson.course'), sentences(l.explain(lang)), lang))
      // Each diagram or graph on its own slide, its caption read aloud.
      ..addAll([for (final (asset, cap) in l.figures) _Slide.figure(tr('video.figure'), asset, (cap[lang] ?? cap['fr']) as String, lang)])
      ..add(_Slide.text(tr('lesson.simpler'), sentences(l.simpler(ex)), ex));
    if (l.examples.isNotEmpty) {
      final a = await widget.state.engine.run(l.examples.first, ex);
      if (a.ok) {
        _slides.add(_Slide.steps(tr('lesson.example'), [a.question, ...a.steps, '→ ${a.answer}'], ex));
      }
    }
    _slides.add(_Slide.title(tr('video.end'), tr('video.end_sub'), ex));
    if (mounted) {
      setState(() {});
      _play();
    }
  }

  /// Reads the current slide from the current line on, then moves on.
  Future<void> _play() async {
    final run = ++_run;
    while (mounted && run == _run && _playing && _s < _slides.length) {
      final sl = _slides[_s];
      if (sl.kind == _Kind.title) {
        setState(() => _line = -1);
        await narrate([sl.heading, if (sl.sub != null) sl.sub!].join('. '), sl.lang, rate: _rate);
      } else {
        for (var k = _line < 0 ? 0 : _line; k < sl.lines.length; k++) {
          if (!mounted || run != _run || !_playing) return;
          setState(() => _line = k);
          _follow(k);
          await narrate(sl.lines[k], sl.lang, rate: _rate);
        }
      }
      if (!mounted || run != _run || !_playing) return;
      if (_s == _slides.length - 1) {
        setState(() => _playing = false);
        return;
      }
      setState(() {
        _s++;
        _line = -1;
        _keys.clear();
      });
    }
  }

  /// Keeps the line being read in view.
  void _follow(int k) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final c = _keys[k]?.currentContext;
      if (c != null && c.mounted) Scrollable.ensureVisible(c, alignment: 0.3, duration: const Duration(milliseconds: 400), curve: Curves.easeOut);
    });
  }

  void _toggle() {
    setState(() => _playing = !_playing);
    if (_playing) {
      _play();
    } else {
      _run++;
      hush();
    }
  }

  void _jump(int d) {
    _run++;
    hush();
    setState(() {
      _s = (_s + d).clamp(0, _slides.length - 1);
      _line = -1;
      _keys.clear();
      _playing = true;
    });
    _play();
  }

  @override
  Widget build(BuildContext context) {
    final rtl = rtlLang(widget.lang);
    const bg = Color(0xFF10261C);
    const fg = Color(0xFFF3F7F2);
    const accent = Color(0xFF8FD6A8);
    return Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        backgroundColor: bg,
        appBar: AppBar(
          backgroundColor: bg,
          foregroundColor: fg,
          title: Text(tr('video.title')),
          actions: [
            // Reading speed.
            TextButton(
              onPressed: () => setState(() => _rate = _rate < 0.4 ? 0.45 : (_rate < 0.5 ? 0.6 : 0.35)),
              child: Text(_rate < 0.4 ? '0.8×' : (_rate < 0.5 ? '1×' : '1.3×'), style: const TextStyle(color: accent, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
        body: _slides.isEmpty
            ? const Center(child: CircularProgressIndicator(color: accent))
            : Column(children: [
                // Progress through the slides.
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(children: [
                    for (var k = 0; k < _slides.length; k++)
                      Expanded(
                        child: Container(
                          height: 4,
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          decoration: BoxDecoration(color: k <= _s ? accent : fg.withValues(alpha: 0.2), borderRadius: BorderRadius.circular(2)),
                        ),
                      ),
                  ]),
                ),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 450),
                    transitionBuilder: (c, a) => FadeTransition(opacity: a, child: SlideTransition(position: Tween(begin: const Offset(0, 0.04), end: Offset.zero).animate(a), child: c)),
                    child: KeyedSubtree(key: ValueKey(_s), child: _slide(_slides[_s], fg, accent)),
                  ),
                ),
                SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                    child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                      IconButton(onPressed: _s > 0 ? () => _jump(-1) : null, icon: const Icon(Icons.skip_previous_rounded), color: fg, iconSize: 36),
                      const SizedBox(width: 16),
                      IconButton.filled(
                        onPressed: _toggle,
                        style: IconButton.styleFrom(backgroundColor: accent, foregroundColor: bg),
                        icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded),
                        iconSize: 44,
                      ),
                      const SizedBox(width: 16),
                      IconButton(onPressed: _s < _slides.length - 1 ? () => _jump(1) : null, icon: const Icon(Icons.skip_next_rounded), color: fg, iconSize: 36),
                    ]),
                  ),
                ),
              ]),
      ),
    );
  }

  Widget _slide(_Slide sl, Color fg, Color accent) {
    final tt = Theme.of(context).textTheme;
    if (sl.kind == _Kind.title) {
      final end = _s == _slides.length - 1;
      return Padding(
        padding: const EdgeInsets.all(28),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Icon(end ? Icons.edit_note_rounded : Icons.school_rounded, color: accent, size: 64),
          const SizedBox(height: 20),
          Text(sl.heading, textAlign: TextAlign.center, style: tt.headlineMedium!.copyWith(color: fg, fontWeight: FontWeight.w800)),
          if (sl.sub != null) ...[
            const SizedBox(height: 10),
            Text(sl.sub!, textAlign: TextAlign.center, style: tt.titleMedium!.copyWith(color: fg.withValues(alpha: 0.75))),
          ],
          if (end) ...[
            const SizedBox(height: 28),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: const Color(0xFF10261C)),
              onPressed: () => Navigator.pop(context, true),
              icon: const Icon(Icons.edit),
              label: Text(tr('lesson.try')),
            ),
          ],
        ]),
      );
    }
    if (sl.kind == _Kind.figure) {
      return ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 8), children: [
        Text(sl.heading, style: tt.titleLarge!.copyWith(color: accent, fontWeight: FontWeight.w800)),
        const SizedBox(height: 16),
        ClipRRect(borderRadius: BorderRadius.circular(12), child: AspectRatio(aspectRatio: 3 / 2, child: SvgPicture.asset(sl.asset!, fit: BoxFit.contain))),
        const SizedBox(height: 16),
        Text(isolateMath(sl.lines.first), textDirection: textDir(sl.lines.first), style: tt.titleMedium!.copyWith(color: fg, height: 1.45)),
      ]);
    }
    // Sentences: the one being read is bright, the read ones dim, the next ones hidden for
    // example steps (they appear as the voice reaches them).
    return ListView(padding: const EdgeInsets.fromLTRB(24, 24, 24, 8), children: [
      Text(sl.heading, style: tt.titleLarge!.copyWith(color: accent, fontWeight: FontWeight.w800)),
      const SizedBox(height: 16),
      for (var k = 0; k < sl.lines.length; k++)
        if (sl.kind == _Kind.text || k <= _line)
          AnimatedDefaultTextStyle(
            duration: const Duration(milliseconds: 300),
            style: (sl.kind == _Kind.steps && k == 0 ? tt.titleMedium! : tt.titleLarge!).copyWith(
              color: k == _line ? fg : fg.withValues(alpha: k < _line ? 0.55 : 0.28),
              fontWeight: k == _line ? FontWeight.w700 : FontWeight.w400,
              height: 1.45,
            ),
            child: Padding(
              key: _keys.putIfAbsent(k, GlobalKey.new),
              padding: const EdgeInsets.only(bottom: 14),
              child: Text(isolateMath(sl.lines[k]), textDirection: textDir(sl.lines[k])),
            ),
          ),
    ]);
  }
}
