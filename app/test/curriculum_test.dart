import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/curriculum.dart';
import 'package:majorbac/l10n.dart';
import 'package:majorbac/topics.dart';

void main() {
  final lessons = jsonDecode(File('assets/lessons.json').readAsStringSync()) as Map<String, dynamic>;

  test('every chapter of every series has its lesson, in the subject\'s language', () {
    for (final s in allSeries) {
      for (final sub in subjectsFor(s)) {
        final chapters = chaptersFor(s, sub);
        expect(chapters, isNotEmpty, reason: '$s $sub');
        for (final c in chapters) {
          if (c.quiz.startsWith('lesson:')) {
            final ls = lessons[c.id] as List?;
            expect(ls, isNotNull, reason: '$s ${c.id}');
            for (final l in ls!) {
              expect((l['explain'] as Map)[teachLangOf(c.id, s)], isNotEmpty, reason: c.id);
              expect((l['exercises'] as List).length, greaterThanOrEqualTo(3), reason: c.id);
            }
          }
        }
      }
    }
  });

  test('subjects taught in Arabic are in Arabic', () {
    for (final s in allSeries) {
      for (final sub in ['arabic', if (s == 'LO') ...['tashri', 'tafsir'] else 'islamic', if (s == 'LM' || s == 'LO') ...['histgeo', 'philo']]) {
        expect(subjectsFor(s), contains(sub));
        for (final c in chaptersFor(s, sub)) {
          expect(teachLangOf(c.id, s), 'ar', reason: '$s ${c.id}');
        }
      }
    }
    expect(subjectsFor('C'), isNot(contains('philo')));
    // Lettres originales: Islamic law and Qur'an commentary, two exams from one book.
    expect(chaptersFor('LO', 'tafsir').map((c) => c.id), ['quran_ahqaf', 'quran_muhammad']);
    expect(chaptersFor('LO', 'tashri').map((c) => c.id), isNot(contains('quran_ahqaf')));
  });

  test('"explain" questions open the right lesson', () {
    expect(lessonAsked('اشرح لي الحرب الباردة'), ('hist_world', 'un_coldwar'));
    expect(lessonAsked('اشرح لي استقلال موريتانيا'), ('hist_liberation', 'liberation'));
    expect(lessonAsked('اشرح لي العول'), ('islam_inheritance', 'faraid'));
    expect(lessonAsked('اشرح لي التضاد'), ('ar_lexis', 'lexis'));
    expect(lessonAsked('اشرح لي منهجية امتحان الفلسفة'), ('phil_method', 'bac_text'));
    expect(lessonAsked('اشرح لي أسلوب النداء'), ('ar_rhetoric', 'nida'));
    expect(lessonAsked('اشرح لي بحور الشعر الحر'), ('ar_rhetoric', 'meters'));
    expect(lessonAsked('اشرح لي الصيد البحري في موريتانيا'), ('geo_economy', 'mauritania_economy'));
    // The math meaning of "الاشتقاق" (differentiation) is unchanged.
    expect(lessonAsked('اشرح لي الاشتقاق'), ('functions', 'derivatives'));
    for (final c in humanities) {
      for (final l in ['fr', 'ar', 'en']) {
        expect(lessonAsked(c.examplesIn(l).first)?.$1, c.id, reason: '${c.id} $l');
      }
    }
  });

  test('Arabic prose keeps its parentheses, math reads left to right', () {
    const lri = '\u2066';
    // Dates and prose brackets stay in the Arabic flow (where brackets mirror).
    expect(isolateMath('ميثاق الأطلسي (14 أغسطس 1941، روزفلت)'), isNot(contains(lri)));
    expect(isolateMath('الحرب الباردة (1947 – 1991)'), isNot(contains(lri)));
    // A formula is isolated.
    // Short formulas do not break across lines: their spaces are non-breaking.
    String plain(String s) => s.replaceAll('\u00A0', ' ').replaceAll('\u2060', '');
    expect(plain(isolateMath('نحسب f(x) = x + 1 عند 2')), contains('${lri}f(x) = x + 1\u2069'));
    expect(isolateMath('المعطيات : m = 200 g ; k = 20 N/m'), contains('20\u00A0N/\u2060m'));
    // Prose punctuation stays outside the isolate ("«…» : T0 = …", a final period).
    expect(plain(isolateMath('العلاقة «الدور الذاتي» : T0 = 2π√(m/k).')), contains('» : ${lri}T0 = 2π√(m/k)\u2069.'));
    // A matrix has no letter: its rows must not be reversed in an Arabic sentence.
    expect(plain(isolateMath('احسب محدد المصفوفة [1 2 ; 3 4]')), contains('$lri[1 2 ; 3 4]\u2069'));
  });
}
