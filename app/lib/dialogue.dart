// Follow-ups in the tutor chat: what the student says after an answer ("pourquoi ?", "un
// autre exemple", "j'ai trouvé 0,63 s", "et si m = 500 g ?") and how to check their answer.

enum Follow { none, hello, thanks, why, another, exercise, check, whatIf }

const _words = <Follow, List<String>>{
  Follow.hello: ['bonjour', 'salut', 'bonsoir', 'hello', 'hi ', 'hey', 'السلام عليكم', 'مرحبا', 'صباح الخير', 'مساء الخير', 'أهلا'],
  Follow.thanks: ['merci', 'thank', 'thanks', 'شكرا', 'جزاك الله', 'بارك الله'],
  Follow.check: ["j'ai trouvé", 'jai trouvé', "j'ai trouve", 'jai trouve', 'ma réponse', 'ma reponse', 'vérifie', 'verifie', 'corrige', 'est-ce juste', 'est ce juste', 'i got', 'my answer', 'check my', 'is it right', 'وجدت', 'جوابي', 'إجابتي', 'تحقق', 'صحح', 'هل هذا صحيح'],
  Follow.why: ['pourquoi', 'comment ça', 'comment ca', 'je comprends pas', 'je ne comprends pas', "j'ai pas compris", 'why', 'how come', "don't understand", 'dont understand', 'لماذا', 'لم أفهم', 'لا أفهم', 'كيف ذلك'],
  Follow.another: ['un autre exemple', 'autre exemple', 'encore un exemple', 'un autre', 'another example', 'another one', 'one more', 'مثال آخر', 'مثالا آخر', 'مثال اخر'],
  Follow.exercise: ['exercice', 'entraîne', 'entraine', 'teste-moi', 'teste moi', 'interroge', 'exercise', 'quiz me', 'test me', 'practice', 'تمرين', 'اختبرني', 'تدرب'],
  Follow.whatIf: ['et si ', 'et pour ', 'et avec ', 'et en ', 'and if ', 'what if ', 'and for ', 'and with ', 'and at ', 'وإذا', 'و إذا', 'ماذا لو', 'وعند', 'و عند'],
};

/// What a short message after an answer asks for. A full new exercise is not a follow-up.
Follow followUp(String text, {required bool hasContext}) {
  final q = '${text.toLowerCase().trim()} ';
  bool has(Follow f) => _words[f]!.any(q.contains);
  if (has(Follow.check) && hasContext) return Follow.check;
  if (has(Follow.whatIf) && hasContext && _startsWithWhatIf(q)) return Follow.whatIf;
  // Long messages with a command word are new questions, not follow-ups.
  final short = q.trim().split(RegExp(r'\s+')).length <= 6;
  if (!short) return Follow.none;
  for (final f in [Follow.another, Follow.exercise, Follow.why, Follow.thanks, Follow.hello]) {
    if (has(f) && (hasContext || f == Follow.hello || f == Follow.thanks)) return f;
  }
  return Follow.none;
}

bool _startsWithWhatIf(String q) => _words[Follow.whatIf]!.any((w) => q.trimLeft().startsWith(w.trimLeft()));

/// The student's answer in a "j'ai trouvé …" message: what follows ":" or the keyword.
String studentAnswer(String text) {
  final colon = text.indexOf(RegExp(r'[:：]'));
  if (colon >= 0) return text.substring(colon + 1).trim();
  final low = text.toLowerCase();
  for (final w in _words[Follow.check]!) {
    final i = low.indexOf(w);
    if (i >= 0) return text.substring(i + w.length).replaceFirst(RegExp(r'^\s*(que|that|أن)\s+'), '').trim();
  }
  return text.trim();
}

const _sup = {'⁻': '-', '⁰': '0', '¹': '1', '²': '2', '³': '3', '⁴': '4', '⁵': '5', '⁶': '6', '⁷': '7', '⁸': '8', '⁹': '9'};

/// The first number of a text: "0,628 s", "3,31×10⁻¹⁹ J", "1.6e-19", "2.10^-3".
double? numberIn(String s) {
  var t = s;
  _sup.forEach((k, v) => t = t.replaceAll(k, v));
  t = t.replaceAll('−', '-').replaceAll(RegExp(r'\s*[×x*]\s*10\s*\^?\s*'), 'e').replaceAllMapped(RegExp(r'(\d)\.10\^?(?=[-+]?\d)'), (m) => '${m[1]}e');
  // Not the index of a symbol ("T0", "v0").
  final m = RegExp(r'(?<![A-Za-z_\d])-?\d+(?:[.,]\d+)?(?:e[-+]?\d+)?').firstMatch(t);
  if (m == null) return null;
  return double.tryParse(m.group(0)!.replaceAll(',', '.'));
}

/// The value part of an answer: "f'(x) = 2x·ln(x) + x" → "2x·ln(x) + x".
String rhs(String answer) {
  final a = answer.replaceAll('\u2066', '').replaceAll('\u2069', '');
  final i = a.lastIndexOf(RegExp(r'[=≈]'));
  return (i >= 0 ? a.substring(i + 1) : a).trim();
}

/// Ready for the engine's parser: "2x·ln(x)" → "2x*ln(x)".
String engineExpr(String s) => s.replaceAll('·', '*').replaceAll('−', '-').replaceAll('×', '*').replaceAll(RegExp(r'\s+'), ' ').trim();

/// Why a numerical answer is off, from the ratio to the right value: the classic slips.
String? slip(double student, double right) {
  if (right == 0) return null;
  final r = student / right;
  bool near(double x) => (r - x).abs() < 0.02 * x.abs();
  if (near(-1)) return 'sign';
  if (near(1000) || near(0.001) || near(1e6) || near(1e-6) || near(3.6) || near(1 / 3.6)) return 'units';
  if (near(2) || near(0.5)) return 'half';
  if (near(10) || near(0.1) || near(100) || near(0.01)) return 'pow10';
  return null;
}

/// Same value within 2 %.
bool sameValue(double a, double b) => (a - b).abs() <= 0.02 * b.abs().clamp(1e-300, double.infinity) || (a - b).abs() < 1e-12;

/// The engine command of a "what if" on a math answer: same verb, new expression or point.
/// "derive x^2 ln x" + "et pour x^3 ?" → "derive x^3"; "limit f at 0" + "et en +∞ ?" → "limit f at +inf".
String? whatIfCommand(String call, String text) {
  final sp = call.indexOf(' ');
  if (sp < 0) return null;
  final verb = call.substring(0, sp);
  var t = text.trim().replaceAll(RegExp(r'[?؟]\s*$'), '').trim();
  for (final w in _words[Follow.whatIf]!) {
    if (t.toLowerCase().startsWith(w.trimLeft())) {
      t = t.substring(w.trimLeft().length).trim();
      break;
    }
  }
  t = t.replaceFirst(RegExp(r'^(la fonction|f\(x\)\s*=|the function|y\s*=|الدالة)\s*', caseSensitive: false), '').trim();
  if (t.isEmpty) return null;
  // A new point for a limit or a tangent.
  final atWords = RegExp(r'^(en|at|عند|في)\s+', caseSensitive: false);
  if (call.contains(' at ') && (atWords.hasMatch(t) || RegExp(r'^[-+]?(∞|inf|\d)').hasMatch(t))) {
    var p = t.replaceFirst(atWords, '').replaceFirst(RegExp(r'^x\s*=\s*'), '').replaceAll('∞', 'inf').replaceAll(' ', '');
    if (p == 'inf') p = '+inf';
    return '${call.substring(0, call.lastIndexOf(' at '))} at $p';
  }
  if (!RegExp(r'[x\d]').hasMatch(t)) return null;
  final at = call.contains(' at ') ? call.substring(call.lastIndexOf(' at ')) : '';
  return '$verb $t$at';
}
