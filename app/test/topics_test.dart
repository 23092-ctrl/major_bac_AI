import 'package:flutter_test/flutter_test.dart';
import 'package:majorbac/topics.dart';

void main() {
  test('explain requests open lessons, exercises are solved', () {
    expect(lessonAsked('Explique-moi les limites'), ('functions', 'limits'));
    expect(lessonAsked("c'est quoi une primitive ?"), ('integrals', 'primitives'));
    expect(lessonAsked('اشرح لي المشتقة'), ('functions', 'derivatives'));
    expect(lessonAsked('explain complex numbers please'), ('complex', 'forms'));
    expect(lessonAsked('je comprends pas la loi binomiale'), ('probability', 'counting'));
    expect(lessonAsked('Explique-moi la dérivée de x² ln x'), isNull);
    expect(lessonAsked('Calcule la limite de ln(x)/x'), isNull);
    expect(lessonAsked("qu'est ce que la guerre froide"), ('hist_world', 'un_coldwar'));
    expect(lessonAsked('متى استقلت موريتانيا'), ('hist_liberation', 'liberation'));
    expect(lessonAsked('lim (1+1/x)^x quand x tend vers +inf'), isNull);
  });
}
