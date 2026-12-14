import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/dialogue.dart';

void main() {
  test('follow-ups are recognised, new questions are not', () {
    expect(followUp('pourquoi ?', hasContext: true), Follow.why);
    expect(followUp('لماذا؟', hasContext: true), Follow.why);
    expect(followUp('Un autre exemple', hasContext: true), Follow.another);
    expect(followUp('give me an exercise', hasContext: true), Follow.exercise);
    expect(followUp("J'ai trouvé : 0,63 s", hasContext: true), Follow.check);
    expect(followUp('et si m = 500 g ?', hasContext: true), Follow.whatIf);
    expect(followUp('Bonjour', hasContext: false), Follow.hello);
    expect(followUp('merci beaucoup', hasContext: false), Follow.thanks);
    expect(followUp('pourquoi ?', hasContext: false), Follow.none);
    expect(followUp('Calculer la dérivée de x^2 ln x', hasContext: true), Follow.none);
    expect(followUp('Pourquoi la dérivée de ln x est-elle 1/x quand x est strictement positif ?', hasContext: true), Follow.none);
  });

  test("the student's answer is read and compared", () {
    expect(studentAnswer("J'ai trouvé : 2x ln x + x"), '2x ln x + x');
    expect(studentAnswer('I got 0.63 s'), '0.63 s');
    expect(numberIn('T0 ≈ 0,628 s'), closeTo(0.628, 1e-9));
    expect(numberIn('E ≈ 3,31×10⁻¹⁹ J'), closeTo(3.31e-19, 1e-30));
    expect(numberIn('1,6.10-19 C'), closeTo(1.6e-19, 1e-30));
    expect(rhs("f'(x) = 2x·ln(x) + x"), '2x·ln(x) + x');
    expect(slip(628, 0.628), 'units');
    expect(slip(0.314, 0.628), 'half');
    expect(slip(-0.628, 0.628), 'sign');
    expect(sameValue(0.63, 0.628), isTrue);
  });

  test('what-if keeps the command and changes the expression or the point', () {
    expect(whatIfCommand('derive x^2 ln x', 'et pour x^3 ln x ?'), 'derive x^3 ln x');
    expect(whatIfCommand('limit ln(x)/x at +inf', 'et en 0+ ?'), 'limit ln(x)/x at 0+');
    expect(whatIfCommand('tangent x^2 at 1', 'et si f(x) = x^3'), 'tangent x^3 at 1');
  });
}
