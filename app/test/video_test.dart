import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/screens/video_lesson.dart';

void main() {
  test('a lesson is cut into sentences the voice reads one by one', () {
    final s = sentences("La dérivée f'(x) mesure la pente. Les règles : (xⁿ)' = n·xⁿ⁻¹ ; (u + v)' = u' + v'. Retiens : 0,5 n'est pas coupé.");
    expect(s.length, 3);
    expect(s.first, "La dérivée f'(x) mesure la pente.");
    expect(s.last, contains('0,5'));
    final ar = sentences('نشأت منظمة الأمم المتحدة بعد فشل عصبة الأمم. أُعلنت المنظمة يوم 24 أكتوبر 1945. أجهزتها ستة.');
    expect(ar.length, 2); // the short last one joins the previous sentence
  });
}
