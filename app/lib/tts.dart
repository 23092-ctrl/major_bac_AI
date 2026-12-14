// Reads explanations aloud with the phone's own voice (works offline when the Arabic,
// French or English voice is installed). Formulas are turned into words first.

import 'l10n.dart';
import 'package:flutter_tts/flutter_tts.dart';

final _tts = FlutterTts();
bool _speaking = false;

const _locales = {'fr': 'fr-FR', 'ar': 'ar-SA', 'en': 'en-US'};

const _words = {
  'fr': {'^2': ' au carré', '²': ' au carré', '^3': ' au cube', '³': ' au cube', '^': ' puissance ', '√': ' racine de ', '·': ' fois ', '×': ' fois ', '/': ' sur ', "'": ' prime ', '→': ' tend vers ', '+∞': ' plus l\'infini', '-∞': ' moins l\'infini', '∞': ' l\'infini', 'ln': ' logarithme de ', '≡': ' congru à ', 'Δ': ' delta ', 'π': ' pi ', '≠': ' différent de ', '≥': ' supérieur ou égal à ', '≤': ' inférieur ou égal à ', '∫': ' intégrale de ', 'ℂ': ' C ', 'ℝ': ' R '},
  'en': {'^2': ' squared', '²': ' squared', '^3': ' cubed', '³': ' cubed', '^': ' to the power ', '√': ' square root of ', '·': ' times ', '×': ' times ', '/': ' over ', "'": ' prime ', '→': ' tends to ', '+∞': ' plus infinity', '-∞': ' minus infinity', '∞': ' infinity', 'ln': ' log of ', '≡': ' congruent to ', 'Δ': ' delta ', 'π': ' pi ', '≠': ' not equal to ', '≥': ' at least ', '≤': ' at most ', '∫': ' integral of ', 'ℂ': ' C ', 'ℝ': ' R '},
  'ar': {'^2': ' تربيع', '²': ' تربيع', '^3': ' مكعب', '³': ' مكعب', '^': ' أس ', '√': ' جذر ', '·': ' ضرب ', '×': ' ضرب ', '/': ' على ', "'": ' مشتقة ', '→': ' يؤول إلى ', '+∞': ' زائد ما لا نهاية', '-∞': ' ناقص ما لا نهاية', '∞': ' ما لا نهاية', 'ln': ' لوغاريتم ', '≡': ' يوافق ', 'Δ': ' دلتا ', 'π': ' باي ', '≠': ' لا يساوي ', '≥': ' أكبر من أو يساوي ', '≤': ' أصغر من أو يساوي ', '∫': ' تكامل ', 'ℂ': ' C ', 'ℝ': ' R '},
};

/// Math symbols as words, so the voice says "x au carré" and not "x circonflexe 2".
String spoken(String text, String lang) {
  var s = text.replaceAll(RegExp('[\u2066\u2069│↗↘‖▸•]'), ' ');
  final base = fallbackLang(lang);
  // Subscripts and superscripts as digits: x₁ → x 1, x² is handled below.
  const sub = {'₀': '0', '₁': '1', '₂': '2', '₃': '3', 'ₙ': 'n'};
  sub.forEach((k, v) => s = s.replaceAll(k, ' $v'));
  final extra = {
    'fr': {'≈': ' environ ', '∪': ' union ', '∈': ' appartient à ', '∅': ' ensemble vide ', '⇔': ' équivaut à ', '=': ' égale ', '<': ' inférieur à ', '>': ' supérieur à '},
    'ar': {'≈': ' تقريبا ', '∪': ' اتحاد ', '∈': ' ينتمي إلى ', '∅': ' المجموعة الخالية ', '⇔': ' يكافئ ', '=': ' يساوي ', '<': ' أصغر من ', '>': ' أكبر من '},
    'en': {'≈': ' about ', '∪': ' union ', '∈': ' in ', '∅': ' empty set ', '⇔': ' is equivalent to ', '=': ' equals ', '<': ' less than ', '>': ' greater than '},
  }[base == 'ar' ? 'ar' : (base == 'en' ? 'en' : 'fr')]!;
  // Order matters: ≤ ≥ are read by the table below, before = < >.
  for (final k in ['≤', '≥']) {
    s = s.replaceAll(k, ' $k ');
  }
  // Interval brackets and separators: "]-∞ ; 2[" → "-∞ , 2".
  s = s.replaceAll(RegExp(r'[\[\]{}]'), ' ').replaceAll(' ; ', ', ');
  // A minus sign between spaces or before a number.
  final minus = {'ar': ' ناقص ', 'en': ' minus '}[base] ?? ' moins ';
  s = s.replaceAll(RegExp(r'(?<=\s|^|\()-(?=\s*[\d∞xa-z(√])'), minus).replaceAll(' - ', minus);
  s = s.replaceAll('+', {'ar': ' زائد ', 'en': ' plus '}[base] ?? ' plus ');
  final w = _words[lang] ?? _words[fallbackLang(lang)] ?? _words['fr']!;
  for (final k in w.keys.toList()..sort((a, b) => b.length.compareTo(a.length))) {
    s = s.replaceAll(k, w[k]!);
  }
  for (final e in extra.entries) {
    s = s.replaceAll(e.key, e.value);
  }
  return s.replaceAll(RegExp(r'[()]'), ' ').replaceAll(RegExp(r'\s+'), ' ').trim();
}

/// The phone's voice for a language: the usual locale if the engine has it, else any variant
/// it has (Google names Arabic "ar-XA", not "ar-SA"); without one, the default voice.
final _picked = <String, String>{};
Future<void> _useVoice(String lang) async {
  final base = fallbackLang(lang);
  final want = _locales[base] ?? 'fr-FR';
  var tag = _picked[base] ?? want;
  if (!_picked.containsKey(base)) {
    try {
      final all = ((await _tts.getLanguages) as List).map((e) => e.toString()).toList();
      if (!all.contains(want)) {
        tag = all.firstWhere((l) => l.toLowerCase().startsWith(base), orElse: () => want);
      }
    } catch (_) {}
    _picked[base] = tag;
  }
  await _tts.setLanguage(tag);
}

Future<void> speak(String text, String lang) async {
  if (_speaking) {
    await _tts.stop();
    _speaking = false;
    return;
  }
  await _useVoice(lang);
  await _tts.setSpeechRate(0.45);
  _tts.setCompletionHandler(() => _speaking = false);
  _speaking = true;
  await _tts.speak(spoken(text, lang));
}

/// Says [text] and returns when the voice has finished (for the video lessons). Without a
/// voice for the language, waits about the time it would take to read it.
Future<void> narrate(String text, String lang, {double rate = 0.45}) async {
  final words = text.split(RegExp(r'\s+')).length;
  final fallback = Duration(milliseconds: (words * 380 / (rate / 0.45)).round().clamp(1200, 20000));
  try {
    await _tts.awaitSpeakCompletion(true);
    await _useVoice(lang);
    await _tts.setSpeechRate(rate);
    _speaking = true;
    final started = DateTime.now();
    // Without a voice for the language, some phones never report the end: give up after
    // the reading time plus a margin.
    final r = await Future.any([_tts.speak(spoken(text, lang)), Future<dynamic>.delayed(fallback * 2, () => -1)]);
    if (r == -1) await _tts.stop();
    _speaking = false;
    // speak() returns at once when there is no voice: keep the reading time anyway.
    final left = fallback - DateTime.now().difference(started);
    if (r != 1 && r != -1 || left > fallback * 0.8) await Future<void>.delayed(left.isNegative ? Duration.zero : left);
  } catch (_) {
    await Future<void>.delayed(fallback);
  }
}

/// Stops the voice.
Future<void> hush() async {
  _speaking = false;
  try {
    await _tts.stop();
  } catch (_) {}
}
