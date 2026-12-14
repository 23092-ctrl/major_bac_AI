import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/engine.dart';

// Needs the native library: `cargo build --release -p majorbac` in ../core.
void main() {
  final lib = File('../core/target/release/libmajorbac.so');
  test('the tutor answers in three languages and makes verified quizzes', () async {
    final e = await Engine.start('assets/tutor.mbai');
    expect(e.hasModel, isTrue);
    final fr = await e.ask('Calcule la dérivée de x^2 ln x', 'fr');
    expect(fr.ok, isTrue);
    expect(fr.call, 'derive x^2 ln x');
    expect(fr.verified, isTrue);
    final ar = await e.ask('احسب نهاية ln(x)/x عندما x يؤول إلى +∞', 'ar');
    expect(ar.call, 'limit ln(x)/x at +inf');
    expect(ar.answer, contains('0'));
    final q = await e.quiz('complex', 42, 'en');
    expect(q.ok, isTrue);
    expect(q.choices.length, greaterThanOrEqualTo(2));
    expect(q.right, inInclusiveRange(0, q.choices.length - 1));
    final phys = await e.ask('Un solide de masse m = 200 g est accroché à un ressort de raideur k = 20 N/m. Calculer la période propre.', 'fr');
    expect(phys.answer, 'T0 ≈ 0,628 s');
    expect(phys.verified, isTrue);
    final gen = await e.ask('Croisement Aa x Aa', 'fr');
    expect(gen.answer, '[A] : 3/4 ; [a] : 1/4');
    final pq = await e.quiz('phys.oscillators', 7, 'ar');
    expect(pq.choices.length, 4);
    final gq = await e.quiz('genetics', 7, 'fr');
    expect(gq.ok, isTrue);
    // Lettres originales: inheritance shares, Islamic measures, and their quizzes.
    final her = await e.ask('توفيت عن زوج وأختين شقيقتين وتركت 140000 أوقية. الفروض: النصف للزوج والثلثان للشقيقتين', 'ar');
    expect(her.call, 'heritage 140000 ; الزوج 1/2 ; الشقيقتين 2/3');
    expect(her.answer, contains('60000'));
    expect(her.verified, isTrue);
    final mes = await e.ask('كم درهما في 7 مثاقيل؟', 'ar');
    expect(mes.call, 'measure 7 مثقال درهم');
    for (final c in ['heritage', 'measures', 'equations']) {
      final lq = await e.quiz(c, 3, 'ar');
      expect(lq.ok, isTrue, reason: c);
      expect(lq.choices.length, greaterThanOrEqualTo(3), reason: c);
    }
    // The question's own formula, not the model's copy of it (it once read x+2=5 as ln x+2=5).
    for (final (q, l, want) in [
      ('x+2=5 resoudre dans R', 'fr', 'S = {3}'),
      ('Résoudre ln(x-3)+ln(x+4)=ln(4x-2)', 'fr', 'S = {5}'),
      ('حل في R المعادلة ln(x-3)+ln(x+4)=ln(4x-2)', 'ar', 'S = {5}'),
      ('Résoudre (ln x)^2 - 3 ln x - 10 = 0', 'fr', 'S = {1/e^2 ; e^5}'),
    ]) {
      final a = await e.ask(q, l);
      expect(a.answer.replaceAll(RegExp('[\u2066\u2069]'), ''), want, reason: q);
    }
    final bad = await e.ask('bonjour', 'fr');
    expect(bad.ok, isFalse);
  }, skip: lib.existsSync() ? false : 'native library not built');
}
