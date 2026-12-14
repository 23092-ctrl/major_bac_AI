import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/tts.dart';

void main() {
  test('formulas are read as words, not symbols', () {
    expect(spoken('S = ]-∞ ; 2[ ∪ ]3 ; +∞[', 'fr'), 'S égale moins l\'infini, 2 union 3, plus l\'infini');
    expect(spoken('x₁ = (-b - √Δ)/(2a)', 'fr'), contains('x 1 égale'));
    expect(spoken('T0 ≈ 0,628 s', 'fr'), 'T0 environ 0,628 s');
    expect(spoken('x² - 5x + 6 = 0', 'ar'), 'x تربيع ناقص 5x زائد 6 يساوي 0');
    expect(spoken('x ≤ 2', 'fr'), 'x inférieur ou égal à 2');
  });
}
