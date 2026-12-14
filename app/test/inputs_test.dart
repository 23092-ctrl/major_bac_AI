import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/inputs.dart';

void main() {
  test('dictation becomes a formula', () {
    expect(spokenToMath('x au carré moins 4 égale 0', 'fr'), 'x^2 - 4 = 0');
    expect(spokenToMath('x squared plus 3 x equals 1', 'en'), 'x^2 + 3 x = 1');
    expect(spokenToMath('x تربيع ناقص 4 يساوي 0', 'ar'), 'x^2 - 4 = 0');
  });

  test('recognized text is cleaned', () {
    expect(cleanMath('f(x) = x2 − 3x ×  2'), 'f(x) = x^2 - 3x * 2');
    expect(cleanMath('Calculer la derivee de x^2 In x'), 'Calculer la derivee de x^2 ln x');
    expect(cleanMath('In(x)/x'), 'ln (x)/x');
  });

  test('a PDF text is cut into exercises with formulas', () {
    const text = 'Baccalauréat 2025\n\nExercice 1\n1) Résoudre e^(2x) - 3e^x + 2 = 0.\n2) Calculer la limite de ln(x)/x en +∞.\n\n'
        'Exercice 2 Soit f(x) = (x^2+1)/(x-1). Étudier f.\n\nBonne chance à tous.';
    final ex = splitExercises(text);
    expect(ex.any((e) => e.contains('e^(2x) - 3e^x + 2 = 0')), isTrue);
    expect(ex.any((e) => e.contains('f(x) = (x^2+1)/(x-1)')), isTrue);
    expect(ex.any((e) => e.contains('Bonne chance')), isFalse);
  });
}
