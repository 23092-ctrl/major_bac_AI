// Other ways to give an exercise than typing: a photo (text recognition on the phone), a
// PDF (its text, cut into exercises) and the voice (the phone's speech recognition). Each
// gives text the student checks and corrects before sending: none of them is perfect.

import 'package:flutter/services.dart';

import 'l10n.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:image_picker/image_picker.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:speech_to_text/speech_to_text.dart';

// ---- photo ----------------------------------------------------------------------------------

/// Text of a photographed exercise (Latin script: French and English; the recognizer that
/// ships with the app has no Arabic model).
Future<String?> textFromPhoto({required bool camera}) async {
  final img = await ImagePicker().pickImage(source: camera ? ImageSource.camera : ImageSource.gallery, maxWidth: 2000);
  if (img == null) return null;
  final rec = TextRecognizer(script: TextRecognitionScript.latin);
  try {
    final r = await rec.processImage(InputImage.fromFilePath(img.path));
    final text = cleanMath(r.blocks.map((b) => b.lines.map((l) => l.text).join(' ')).join(' '));
    // Without a heading like "Exercice 3".
    return text.replaceFirst(RegExp(r'^(Exercice|Exercise|Exo)\s*\d*\s*[:.]?\s*', caseSensitive: false), '');
  } finally {
    rec.close();
  }
}

/// Common recognition slips in formulas: ×, −, x2 written as an exponent, spaces.
String cleanMath(String s) => s
    .replaceAll('×', '*')
    .replaceAll('−', '-')
    .replaceAll('–', '-')
    .replaceAllMapped(RegExp(r'\b([xz])([23])\b'), (m) => '${m[1]}^${m[2]}')
    // "ln" is often read as "In" (capital i) or "1n".
    .replaceAllMapped(RegExp(r'\b(In|1n|ln)\s*(?=[x(|0-9])'), (m) => 'ln ')
    .replaceAll(RegExp(r'[ \t]+'), ' ')
    .trim();

// ---- PDF ------------------------------------------------------------------------------------

/// The exercises of a PDF: lines or sentences that contain a formula.
Future<List<String>?> exercisesFromPdf() async {
  final files = await FilePicker.pickFiles(type: FileType.custom, allowedExtensions: ['pdf']);
  final path = files.firstOrNull?.path;
  if (path == null) return null;
  final doc = await PdfDocument.openFile(path);
  final text = StringBuffer();
  try {
    for (final p in doc.pages) {
      final t = await p.loadText();
      if (t != null) text.writeln(t.fullText);
    }
  } finally {
    await doc.dispose();
  }
  return splitExercises(text.toString());
}

/// Cuts a text into candidate exercises: sentences with a formula, at most 40.
List<String> splitExercises(String text) {
  final math = RegExp(r'(=|[a-z]\(x\)|\bx\s*[\^²³+\-*/]|\d\s*x\b|\bln\b|\be\^|∫|lim|√|≡|\bz\s*[\^²+\-=])');
  final out = <String>[];
  for (final raw in text.split(RegExp(r'\n\s*\n|\n(?=\s*(\d+[).]|[a-z]\)|Exercice|Exercise|تمرين))'))) {
    // Without the numbering ("1)", "a.", "Exercice 2") that heads the line.
    final s = cleanMath(raw.replaceAll('\n', ' ')).replaceFirst(RegExp(r'^((Exercice|Exercise|تمرين)\s*\d*\s*[:.]?\s*)?(\d+|[a-z])\s*[).]\s*|^(Exercice|Exercise|تمرين)\s*\d*\s*[:.]?\s*', caseSensitive: false), '');
    if (s.length >= 6 && s.length <= 300 && math.hasMatch(s) && !out.contains(s)) out.add(s);
    if (out.length == 40) break;
  }
  return out;
}

// ---- voice ----------------------------------------------------------------------------------

final _speech = SpeechToText();

/// Listens once and returns what was said, written as math. Uses the phone's recognizer
/// (offline when its language pack is installed).
/// Why the last dictation gave nothing: 'pack' when the language is not installed on the
/// phone (offline recognition needs it), 'other' for any other error, null if none.
String? dictationError;

Future<String?> listen(String lang, void Function(String partial) onPartial) async {
  dictationError = null;
  if (!await _speech.initialize(onError: (e) {
    final m = e.errorMsg;
    dictationError = (m.contains('language') || m.contains('error_server_disconnected')) ? 'pack' : (m == 'error_no_match' || m == 'error_speech_timeout' ? null : 'other');
  })) {
    return null;
  }
  // A locale the phone knows: the usual one, else any variant of the language (ar_EG, ar_MA…).
  final want = {'fr': 'fr_FR', 'ar': 'ar_SA', 'en': 'en_US'}[fallbackLang(lang)] ?? 'fr_FR';
  var locale = want;
  try {
    final known = (await _speech.locales()).map((l) => l.localeId).toList();
    if (known.isNotEmpty && !known.contains(want)) {
      locale = known.firstWhere((l) => l.startsWith(want.substring(0, 2)), orElse: () => want);
    }
  } catch (_) {}
  String last = '';
  await _speech.listen(
    onResult: (r) {
      last = spokenToMath(r.recognizedWords, lang);
      onPartial(last);
    },
    listenOptions: SpeechListenOptions(localeId: locale, listenFor: const Duration(seconds: 20), pauseFor: const Duration(seconds: 3), partialResults: true),
  );
  while (_speech.isListening) {
    await Future<void>.delayed(const Duration(milliseconds: 200));
  }
  // The error ("language not supported") can arrive just after listening stops.
  if (last.isEmpty) await Future<void>.delayed(const Duration(milliseconds: 500));
  return last.isEmpty ? null : last;
}

Future<void> stopListening() => _speech.stop();

const _voice = MethodChannel('majorbac/voice');

/// The phone's dictation dialog (Google app, online): for a language the offline recognizer
/// does not have, like Arabic on many phones. Null when there is none or nothing was said.
Future<String?> systemDictation(String lang) async {
  final tag = {'fr': 'fr-FR', 'ar': 'ar-SA', 'en': 'en-US'}[fallbackLang(lang)] ?? 'fr-FR';
  try {
    final t = await _voice.invokeMethod<String>('recognize', {'lang': tag, 'prompt': tr('in.voice')});
    return t == null || t.trim().isEmpty ? null : spokenToMath(t, lang);
  } catch (_) {
    return null;
  }
}

const _spoken = {
  'fr': {' au carré': '^2', ' au cube': '^3', ' puissance ': '^', ' plus ': ' + ', ' moins ': ' - ', ' fois ': ' * ', ' divisé par ': ' / ', ' sur ': ' / ', ' égale ': ' = ', ' égal ': ' = ', 'racine de ': '√', 'logarithme de ': 'ln ', 'exponentielle de ': 'e^', ' prime': "'", 'l\'infini': '∞', 'pi': 'π'},
  'en': {' squared': '^2', ' cubed': '^3', ' to the power ': '^', ' plus ': ' + ', ' minus ': ' - ', ' times ': ' * ', ' divided by ': ' / ', ' over ': ' / ', ' equals ': ' = ', ' equal ': ' = ', 'square root of ': '√', 'log of ': 'ln ', 'e to the ': 'e^', ' prime': "'", 'infinity': '∞', 'pi': 'π'},
  'ar': {' تربيع': '^2', ' مكعب': '^3', ' أس ': '^', ' زائد ': ' + ', ' ناقص ': ' - ', ' ضرب ': ' * ', ' على ': ' / ', ' يساوي ': ' = ', 'جذر ': '√', 'لوغاريتم ': 'ln ', 'ما لا نهاية': '∞', 'باي': 'π'},
};

/// "x au carré moins 4 égale 0" → "x^2 - 4 = 0".
String spokenToMath(String s, String lang) {
  var out = ' $s ';
  final w = _spoken[lang] ?? _spoken[fallbackLang(lang)] ?? _spoken['fr']!;
  for (final k in w.keys.toList()..sort((a, b) => b.length.compareTo(a.length))) {
    out = out.replaceAll(k, w[k]!);
  }
  return out.replaceAll(RegExp(r'\s+'), ' ').trim();
}
