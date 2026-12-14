// Write an exercise with the finger: ML Kit digital-ink recognition, on the phone. The model
// of a language is downloaded once (about 20 MB, the only part that needs a connection), then
// it works offline. Like the photo and the voice, the text lands in the input field so the
// student can check it before sending.

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:google_mlkit_digital_ink_recognition/google_mlkit_digital_ink_recognition.dart' as ink;

import '../l10n.dart';

/// The recognized text, or null.
Future<String?> writeByHand(BuildContext context) =>
    Navigator.of(context).push<String>(MaterialPageRoute(builder: (_) => const HandwritingScreen()));

class HandwritingScreen extends StatefulWidget {
  const HandwritingScreen({super.key});

  @override
  State<HandwritingScreen> createState() => _HandwritingScreenState();
}

enum _Model { checking, missing, downloading, ready, failed }

class _HandwritingScreenState extends State<HandwritingScreen> {
  // Digits, x, +, = and Latin letters with French; Arabic text with Arabic.
  String _lang = fallbackLang(appLang.value) == 'ar' ? 'ar' : 'fr';
  // ML Kit's model tags: "fr" alone names no model, French is "fr-FR".
  String get _tag => _lang == 'ar' ? 'ar' : 'fr-FR';
  String? _failure;
  final _strokes = <List<(Offset, int)>>[];
  final _manager = ink.DigitalInkRecognizerModelManager();
  _Model _model = _Model.checking;
  List<String> _candidates = [];
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _check();
  }

  Future<void> _check() async {
    setState(() => _model = _Model.checking);
    try {
      final ok = await _manager.isModelDownloaded(_tag);
      if (mounted) setState(() => _model = ok ? _Model.ready : _Model.missing);
    } catch (_) {
      if (mounted) setState(() => _model = _Model.failed);
    }
  }

  Future<void> _download() async {
    setState(() => _model = _Model.downloading);
    try {
      // Offline, ML Kit would wait for a network forever: check first, and give up after a while.
      final net = await InternetAddress.lookup('dl.google.com').timeout(const Duration(seconds: 5));
      if (net.isEmpty) throw const SocketException('offline');
      final ok = await _manager.downloadModel(_tag, isWifiRequired: false).timeout(const Duration(minutes: 5));
      if (mounted) setState(() => _model = ok ? _Model.ready : _Model.failed);
    } catch (_) {
      if (mounted) setState(() => _model = _Model.failed);
    }
  }

  Future<void> _recognize() async {
    if (_strokes.isEmpty || _model != _Model.ready) return;
    setState(() => _busy = true);
    final r = ink.DigitalInkRecognizer(languageCode: _tag);
    try {
      final i = ink.Ink()
        ..strokes = [
          for (final s in _strokes) ink.Stroke()..points = [for (final (p, t) in s) ink.StrokePoint(x: p.dx, y: p.dy, t: t)],
        ];
      final c = await r.recognize(i);
      setState(() => _candidates = c.map((x) => _clean(x.text)).where((t) => t.isNotEmpty).toSet().take(4).toList());
      _failure = c.isEmpty ? tr('hw.nothing') : null;
    } catch (e) {
      // Shown, not swallowed: "model not downloaded", a recognizer error…
      setState(() {
        _candidates = [];
        _failure = '${tr('hw.error')} ${e is Exception ? e.toString().replaceFirst('Exception: ', '') : ''}'.trim();
      });
    } finally {
      await r.close();
      if (mounted) setState(() => _busy = false);
    }
  }

  /// The recognizer's × and ÷ as the engine writes them. Exponents written high come back
  /// as plain digits ("x2"); the student fixes them in the field before sending.
  static String _clean(String s) => s.replaceAll('×', '*').replaceAll('÷', '/').trim();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(tr('hw.title'))),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          SegmentedButton<String>(
            showSelectedIcon: false,
            segments: const [ButtonSegment(value: 'fr', label: Text('Abc 123')), ButtonSegment(value: 'ar', label: Text('أبجد'))],
            selected: {_lang},
            onSelectionChanged: (v) {
              setState(() {
                _lang = v.first;
                _candidates = [];
              });
              _check();
            },
          ),
          const SizedBox(height: 12),
          if (_model == _Model.missing || _model == _Model.downloading || _model == _Model.failed)
            Card(
              elevation: 0,
              color: cs.surfaceContainerLow,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Text(tr(_model == _Model.failed ? 'hw.failed' : 'hw.need_model'), style: tt.bodyMedium),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _model == _Model.downloading ? null : _download,
                    icon: _model == _Model.downloading ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.download),
                    label: Text(tr('hw.download')),
                  ),
                ]),
              ),
            ),
          Expanded(
            child: Container(
              margin: const EdgeInsets.only(top: 8),
              decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: cs.outlineVariant)),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: GestureDetector(
                  onPanStart: (d) => setState(() => _strokes.add([(d.localPosition, DateTime.now().millisecondsSinceEpoch)])),
                  onPanUpdate: (d) => setState(() => _strokes.last.add((d.localPosition, DateTime.now().millisecondsSinceEpoch))),
                  onPanEnd: (_) => _recognize(),
                  child: CustomPaint(painter: _InkPainter(_strokes), child: const SizedBox.expand()),
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(_failure ?? tr('hw.hint'), style: tt.bodySmall!.copyWith(color: _failure == null ? null : cs.error), textAlign: TextAlign.center),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: [
            for (final c in _candidates)
              ActionChip(
                label: Text(c, textDirection: textDir(c)),
                onPressed: () => Navigator.pop(context, c),
              ),
          ]),
          const SizedBox(height: 8),
          Row(children: [
            TextButton.icon(
              onPressed: _strokes.isEmpty
                  ? null
                  : () => setState(() {
                        _strokes.clear();
                        _candidates = [];
                      }),
              icon: const Icon(Icons.delete_outline),
              label: Text(tr('hw.clear')),
            ),
            TextButton.icon(
              onPressed: _strokes.isEmpty
                  ? null
                  : () {
                      setState(() => _strokes.removeLast());
                      _recognize();
                    },
              icon: const Icon(Icons.undo),
              label: Text(tr('hw.undo')),
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: _candidates.isEmpty || _busy ? null : () => Navigator.pop(context, _candidates.first),
              icon: const Icon(Icons.check),
              label: Text(tr('hw.use')),
            ),
          ]),
        ]),
      ),
    );
  }
}

class _InkPainter extends CustomPainter {
  _InkPainter(this.strokes);
  final List<List<(Offset, int)>> strokes;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = const Color(0xFF1B2A22)
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..style = PaintingStyle.stroke;
    for (final s in strokes) {
      final path = Path()..moveTo(s.first.$1.dx, s.first.$1.dy);
      for (final (o, _) in s.skip(1)) {
        path.lineTo(o.dx, o.dy);
      }
      if (s.length == 1) path.lineTo(s.first.$1.dx + 0.1, s.first.$1.dy);
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(_InkPainter old) => true;
}
