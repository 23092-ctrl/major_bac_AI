// The official 7AS syllabus (IPN textbooks, Séries C, D, Lettres modernes and Lettres
// originales): chapters, the quiz family each one draws from, and typical exercises the tutor
// solves.

import 'l10n.dart';

class Chapter {
  const Chapter(this.id, this.quiz, this.title, this.examples);
  final String id;

  /// Quiz family in the engine (`mathe::quiz::CHAPTERS`).
  final String quiz;
  final Map<String, String> title;

  /// Typical questions, in each language.
  final Map<String, List<String>> examples;

  String name(String lang) => title[lang] ?? title[fallbackLang(lang)] ?? title['fr']!;
  List<String> examplesIn(String lang) => examples[lang] ?? examples[fallbackLang(lang)] ?? examples['fr']!;
}

const _matrices = Chapter('matrices', 'matrices', {'fr': 'Systèmes linéaires et matrices', 'ar': 'الجمل الخطية والمصفوفات', 'en': 'Linear systems and matrices'}, {
  'fr': ['Calculer le déterminant de [1 2 ; 3 4]', 'Inverse de la matrice [2 1 ; 1 1]', 'Calculer A^n pour A = [4 1 ; 2 3]', 'Résoudre le système : x + y = 3 ; 2x - y = 0'],
  'ar': ['احسب محدد المصفوفة [1 2 ; 3 4]', 'احسب مقلوب المصفوفة [2 1 ; 1 1]', 'القيم الذاتية للمصفوفة [4 1 ; 2 3]'],
  'en': ['Determinant of the matrix [1 2 ; 3 4]', 'Inverse of the matrix [2 1 ; 1 1]', 'Compute A^n for A = [4 1 ; 2 3]'],
});
const _arith = Chapter('arithmetic', 'arithmetic', {'fr': 'Arithmétique', 'ar': 'الحسابيات', 'en': 'Arithmetic'}, {
  'fr': ['PGCD de 84 et 36', 'Reste de la division de 3^2026 par 7', 'Résoudre dans ℤ² 17x + 5y = 3', 'Résoudre 3x ≡ 4 [7]'],
  'ar': ['القاسم المشترك الأكبر لـ 84 و 36', 'باقي قسمة 3^2026 على 7', 'حل في ℤ² المعادلة 17x + 5y = 3'],
  'en': ['gcd of 84 and 36', 'Remainder of 3^2026 divided by 7', 'Solve in integers 17x + 5y = 3'],
});
const _complex = Chapter('complex', 'complex', {'fr': 'Nombres complexes', 'ar': 'الأعداد المركبة', 'en': 'Complex numbers'}, {
  'fr': ['Module et argument de 1 + i', 'Résoudre dans ℂ z^2 - 2z + 5 = 0', 'Résoudre dans ℂ z^3 = 8', 'Forme exponentielle de √3 + i'],
  'ar': ['الطويلة والعمدة للعدد 1 + i', 'حل في ℂ المعادلة z^2 - 2z + 5 = 0', 'حل في ℂ المعادلة z^3 = 8'],
  'en': ['Modulus and argument of 1 + i', 'Solve in ℂ: z^2 - 2z + 5 = 0', 'Solve in ℂ: z^3 = 8'],
});
const _transfo = Chapter('transformations', 'transformations', {'fr': 'Transformations', 'ar': 'التحويلات', 'en': 'Transformations'}, {
  'fr': ['Nature de la transformation z\' = (1 + i)z + 2', 'Déterminer la similitude directe qui transforme 1 en i et i en -1', 'Nature de l\'application x\' = x - y + 1, y\' = x + y'],
  'ar': ['ما طبيعة التحويل z\' = (1 + i)z + 2 ؟', 'عين التشابه المباشر الذي يحول 1 إلى i و i إلى -1'],
  'en': ['Nature of the transformation z\' = (1 + i)z + 2', 'Find the direct similarity mapping 1 to i and i to -1'],
});
const _functions = Chapter('functions', 'limits|derivatives', {'fr': 'Limites, continuité, dérivation', 'ar': 'النهايات والاستمرار والاشتقاق', 'en': 'Limits, continuity, derivatives'}, {
  'fr': ['Limite de ln(x)/x en +∞', 'Limite de (e^x - 1)/x en 0', 'Dérivée de x^2 ln x', 'Tangente à x^2 ln x en x = 1'],
  'ar': ['نهاية ln(x)/x عند +∞', 'مشتقة x^2 ln x', 'معادلة المماس لمنحنى x^2 ln x عند النقطة ذات الفاصلة 1'],
  'en': ['Limit of ln(x)/x at +∞', 'Derivative of x^2 ln x', 'Tangent to x^2 ln x at x = 1'],
});
const _study = Chapter('study', 'study', {'fr': 'Étude de fonctions', 'ar': 'دراسة الدوال', 'en': 'Function study'}, {
  'fr': ['Étudier la fonction f(x) = (x^2 + 1)/(x - 1)', 'Étudier f(x) = x ln x', 'Tableau de variations de (x + 1)e^(-x)'],
  'ar': ['ادرس الدالة f(x) = (x^2 + 1)/(x - 1)', 'جدول تغيرات الدالة x ln x'],
  'en': ['Study the function f(x) = (x^2 + 1)/(x - 1)', 'Variation table of x ln x'],
});
const _lnexp = Chapter('lnexp', 'lnexp', {'fr': 'Logarithme et exponentielle', 'ar': 'اللوغاريتم والأسية', 'en': 'Logarithm and exponential'}, {
  'fr': ['Résoudre e^(2x) - 3e^x + 2 = 0', 'Résoudre ln(x) > 1', 'Résoudre ln(x)^2 - ln x - 2 = 0'],
  'ar': ['حل المعادلة e^(2x) - 3e^x + 2 = 0', 'حل المتراجحة ln(x) > 1'],
  'en': ['Solve e^(2x) - 3e^x + 2 = 0', 'Solve ln(x) > 1'],
});
const _sequences = Chapter('sequences', 'sequences', {'fr': 'Suites numériques', 'ar': 'المتتاليات العددية', 'en': 'Sequences'}, {
  'fr': ['u₀ = 2 et uₙ₊₁ = 0.5uₙ + 3. Exprimer uₙ en fonction de n.', 'Limite de la suite uₙ = (2n + 1)/(n + 1)', 'Calculer la somme des 2k + 1 pour k allant de 0 à n'],
  'ar': ['u₀ = 2 و uₙ₊₁ = 0.5uₙ + 3. ادرس المتتالية.', 'نهاية المتتالية uₙ = (2n + 1)/(n + 1)'],
  'en': ['u₀ = 2 and uₙ₊₁ = 0.5uₙ + 3. Study the sequence.', 'Limit of the sequence uₙ = (2n + 1)/(n + 1)'],
});
const _integrals = Chapter('integrals', 'integrals', {'fr': 'Calcul intégral', 'ar': 'الحساب التكاملي', 'en': 'Integrals'}, {
  'fr': ['Primitive de x e^x', 'Calculer l\'intégrale de 0 à 1 de x e^x', 'Aire entre la courbe de x^2 - 1 et l\'axe des abscisses de 0 à 2'],
  'ar': ['دالة أصلية لـ x e^x', 'احسب التكامل من 0 إلى 1 للدالة x e^x'],
  'en': ['Antiderivative of x e^x', 'Compute the integral of x e^x from 0 to 1'],
});
const _ode = Chapter('ode', 'ode', {'fr': 'Équations différentielles', 'ar': 'المعادلات التفاضلية', 'en': 'Differential equations'}, {
  'fr': ['Résoudre y\' = 2y + 3', 'Résoudre y\'\' + 4y = 0 avec y(0) = 1 et y\'(0) = 2', 'Résoudre y\'\' - 3y\' + 2y = 0'],
  'ar': ['حل المعادلة التفاضلية y\' = 2y + 3', 'حل المعادلة التفاضلية y\'\' + 4y = 0'],
  'en': ['Solve y\' = 2y + 3', 'Solve the differential equation y\'\' + 4y = 0'],
});
const _vectors = Chapter('vectors', 'geometry', {'fr': 'Calcul vectoriel', 'ar': 'الحساب الشعاعي', 'en': 'Vectors'}, {
  'fr': ['Barycentre de A(1,2):2 ; B(3,4):-1 ; C(0,1):1', 'Équation du plan passant par A(1,0,0) B(0,1,0) C(0,0,1)', 'Produit scalaire et produit vectoriel de u(1,2,3) v(4,5,6)'],
  'ar': ['مرجح النقط المثقلة A(1,2):2 ; B(3,4):-1 ; C(0,1):1', 'معادلة المستوي المار بـ A(1,0,0) B(0,1,0) C(0,0,1)'],
  'en': ['Barycentre of A(1,2):2 ; B(3,4):-1 ; C(0,1):1', 'Equation of the plane through A(1,0,0) B(0,1,0) C(0,0,1)'],
});
const _param = Chapter('param', 'lesson:param', {'fr': 'Courbes paramétrées', 'ar': 'المنحنيات الوسيطية', 'en': 'Parametric curves'}, {
  'fr': ['Étudier la courbe paramétrée x(t) = cos t, y(t) = sin(2t)', 'Étudier la courbe paramétrée x(t) = t^2 - 2t, y(t) = t^3 - 3t'],
  'ar': ['ادرس المنحنى الوسيطي x(t) = cos t، y(t) = sin(2t)'],
  'en': ['Study the parametric curve x(t) = cos t, y(t) = sin(2t)'],
});
const _conics = Chapter('conics', 'conics', {'fr': 'Coniques', 'ar': 'المخروطيات', 'en': 'Conics'}, {
  'fr': ['Nature de la courbe 9x^2 + 4y^2 - 36 = 0', 'Nature de la courbe y^2 - 4x = 0'],
  'ar': ['طبيعة المنحنى ذي المعادلة 9x^2 + 4y^2 - 36 = 0'],
  'en': ['Nature of the curve 9x^2 + 4y^2 - 36 = 0'],
});
const _proba = Chapter('probability', 'probability', {'fr': 'Probabilités et échantillonnage', 'ar': 'الاحتمالات والمعاينة', 'en': 'Probability and sampling'}, {
  'fr': ['X suit la loi binomiale B(5 ; 1/3). Calculer P(X = 2)', 'Combien de façons de choisir 3 élèves parmi 10 ?', 'Intervalle de fluctuation pour p = 0.5 et n = 100', 'P(A) = 0.3, P(B sachant A) = 0.4, P(B sachant non A) = 0.1. Calculer P(B) et P(A sachant B)'],
  'ar': ['X يتبع القانون الثنائي B(5 ; 1/3). احسب P(X = 2)', 'بكم طريقة نختار 3 تلاميذ من بين 10 ؟'],
  'en': ['X ~ B(5, 1/3), compute P(X = 2)', 'How many ways to choose 3 students out of 10?'],
});

const _equations = Chapter('equations', 'equations', {'fr': 'Équations et inéquations', 'ar': 'المعادلات والمتراجحات', 'en': 'Equations and inequations'}, {
  'fr': ['Résoudre x^2 - 5x + 6 = 0', 'Résoudre x^2 - 5x + 6 > 0', 'Résoudre 2x + 3 <= 7'],
  'ar': ['حل المعادلة x^2 - 5x + 6 = 0', 'حل المتراجحة x^2 - 5x + 6 > 0', 'حل المتراجحة 2x + 3 <= 7'],
  'en': ['Solve x^2 - 5x + 6 = 0', 'Solve x^2 - 5x + 6 > 0', 'Solve 2x + 3 <= 7'],
});
const _heritage = Chapter('heritage', 'heritage', {'fr': 'Calcul de la succession', 'ar': 'حساب التركة', 'en': 'Inheritance shares'}, {
  'fr': ['Partager 140000 UM en héritage : 1/2 pour le mari, 1/3 pour la mère et le reste au frère'],
  'ar': ['توفيت عن زوج وأختين شقيقتين وتركت 140000 أوقية. الفروض: النصف للزوج والثلثان للشقيقتين', 'توفي عن زوجة وبنتين وأب وترك 240000 أوقية. الفروض: الثمن للزوجة و2/3 للبنتين و1/6 للأب والباقي للأب تعصيبا'],
  'en': ['Share an estate of 60000: 1/4 to the wife, 2/3 to the two daughters, the rest to the brother'],
});
const _measures = Chapter('measures', 'measures', {'fr': 'Mesures islamiques', 'ar': 'المقاييس الإسلامية', 'en': 'Islamic measures'}, {
  'fr': ['Convertir 3 wasq en kg', 'Combien de dirhams dans 7 mithqal ?'],
  'ar': ['كم درهما في 7 مثاقيل؟', 'حول 3 أوسق إلى kg', 'كم يساوي الصاع بالكيلوغرام؟'],
  'en': ['Convert 3 wasq to kg', 'How many dirhams in 7 mithqal?'],
});

/// Série C: the 15 chapters of the IPN 7AS textbook (both "Calcul vectoriel" and both
/// "Transformations" chapters merged here).
const seriesC = [_matrices, _arith, _complex, _functions, _study, _lnexp, _integrals, _ode, _vectors, _transfo, _param, _conics, _proba];

/// Série D: the 8 chapters of the IPN 7AS textbook.
const seriesD = [_complex, _functions, _study, _lnexp, _sequences, _integrals, _ode, _proba];

/// Lettres modernes: the 6 chapters of the IPN 7AS LM textbook (in French).
const seriesLM = [_equations, _functions, _study, _lnexp, _sequences, _proba];

/// Lettres originales: the 6 chapters of the IPN 7AS LO textbook (in Arabic), the 5th one
/// « تنظيم المعطيات » split into its units (inheritance, Islamic measures, counting).
const seriesLO = [_equations, _functions, _study, _lnexp, _sequences, _heritage, _measures, _proba];

const allSeries = ['C', 'D', 'LM', 'LO'];

/// Every math chapter of every series, each once.
final allMath = {for (final c in [...seriesC, ...seriesD, ...seriesLM, ...seriesLO]) c.id: c}.values.toList();

// ---- physics-chemistry and natural sciences ---------------------------------------------------
// Quiz families: `phys.<chapter>` (engine, numbers varied), `genetics` (engine crosses) and
// `lesson:<chapter>` (the lesson's own multiple-choice questions).

Chapter _sci(String id, String quiz, String fr, String ar, String en, List<String> exFr, List<String> exAr, List<String> exEn) =>
    Chapter(id, quiz, {'fr': fr, 'ar': ar, 'en': en}, {'fr': exFr, 'ar': exAr, 'en': exEn});

final physicsChemistry = [
  _sci('dynamics', 'phys.dynamics', 'Dynamique du point matériel', 'تحريك النقطة المادية', 'Dynamics of a point mass',
      ['Une voiture roule à v = 72 km/h. Sa masse est m = 1 t. Calculer son énergie cinétique.', 'Un solide part de v0 = 2 m/s avec a = 1,5 m/s². Calculer sa vitesse après t = 4 s.'],
      ['احسب الطاقة الحركية لسيارة كتلتها m = 1 t وسرعتها v = 72 km/h'], ['A car of mass m = 1 t moves at v = 72 km/h. Find its kinetic energy.']),
  _sci('applications', 'phys.applications', 'Projectiles et satellites', 'القذائف والأقمار الاصطناعية', 'Projectiles and satellites',
      ['Un projectile est lancé avec v0 = 20 m/s sous un angle α = 45°. Calculer sa portée.', 'Un satellite tourne autour de la Terre à r = 7000 km. M = 6×10^24 kg. Calculer sa vitesse.'],
      ['قذيفة أطلقت بسرعة v0 = 20 m/s وزاوية α = 45°. احسب المدى'], ['A projectile is launched at v0 = 20 m/s and α = 45°. Find its range.']),
  _sci('oscillators', 'phys.oscillators', 'Pendules élastique et simple', 'النواس المرن والبسيط', 'Spring and simple pendulums',
      ['Un solide de masse m = 200 g est accroché à un ressort de raideur k = 20 N/m. Calculer la période propre T0.', 'Un pendule simple de longueur l = 1 m. Calculer sa période.'],
      ['احسب الدور الذاتي لنواس مرن كتلته m = 200 g وصلابة نابضه k = 20 N/m'], ['A spring of stiffness k = 50 N/m oscillates with amplitude Xm = 4 cm. Find the mechanical energy.']),
  _sci('magnetic', 'phys.magnetic', 'Particule chargée dans un champ magnétique', 'جسيم مشحون في حقل مغناطيسي', 'Charged particle in a magnetic field',
      ['Un électron de vitesse v = 2×10^6 m/s entre dans un champ B = 1 mT. m = 9,1.10-31 kg, q = 1,6.10-19 C. Calculer le rayon R de la trajectoire.'],
      ['إلكترون سرعته v = 2×10^6 m/s يدخل حقلا B = 1 mT. m = 9,1.10-31 kg و q = 1,6.10-19 C. احسب نصف قطر المسار R'], ['An electron with v = 2×10^6 m/s enters a field B = 1 mT. m = 9.1e-31 kg, q = 1.6e-19 C. Find the radius R.']),
  _sci('induction', 'phys.induction', 'Induction magnétique', 'التحريض الكهرومغناطيسي', 'Electromagnetic induction',
      ['Une tige de longueur l = 10 cm glisse à v = 2 m/s dans un champ B = 0,5 T. Calculer la f.é.m. induite e.'],
      ['ساق طولها l = 10 cm تنزلق بسرعة v = 2 m/s في حقل B = 0,5 T. احسب e'], ['A rod of length l = 10 cm slides at v = 2 m/s in B = 0.5 T. Find the induced emf e.']),
  _sci('electricity', 'phys.electricity', 'Dipôles RC, RL et circuit LC', 'ثنائيات القطب RC و RL والدارة LC', 'RC, RL and LC circuits',
      ['On donne L = 0,1 H et C = 10 µF. Calculer la période propre T0.', 'Un condensateur C = 2 µF est chargé sous U = 12 V. Calculer l\'énergie stockée.'],
      ['مكثف سعته C = 2 µF مشحون تحت توتر U = 12 V. احسب الطاقة المخزنة'], ['A capacitor C = 2 µF is charged at U = 12 V. Find the stored energy.']),
  _sci('waves', 'phys.waves', 'Propagation d\'une onde', 'انتشار موجة', 'Wave propagation',
      ['Une onde se propage à v = 340 m/s avec une période T = 2 ms. Calculer la longueur d\'onde λ.'],
      ['موجة تنتشر بسرعة v = 340 m/s ودورها T = 2 ms. احسب طول الموجة λ'], ['A wave travels at v = 340 m/s with period T = 2 ms. Find the wavelength λ.']),
  _sci('interference', 'phys.interference', 'Interférences lumineuses', 'تداخل الضوء', 'Interference of light',
      ['Fentes de Young : a = 0,5 mm, D = 1 m, λ = 600 nm. Calculer l\'interfrange i.'],
      ['شقا يونغ: a = 0,5 mm و D = 1 m و λ = 600 nm. احسب i'], ['Young\'s slits: a = 0.5 mm, D = 1 m, λ = 600 nm. Find the fringe spacing i.']),
  _sci('atom', 'phys.atom', 'Niveaux d\'énergie de l\'atome', 'مستويات طاقة الذرة', 'Energy levels of the atom',
      ['Calculer l\'énergie du niveau n = 3 de l\'atome d\'hydrogène.', 'Calculer l\'énergie d\'un photon de longueur d\'onde λ = 600 nm.'],
      ['احسب طاقة فوتون طول موجته λ = 600 nm'], ['Find the energy of a photon of wavelength λ = 600 nm.']),
  _sci('photoelectric', 'phys.photoelectric', 'Effet photoélectrique', 'الظاهرة الكهرضوئية', 'Photoelectric effect',
      ['Un métal de travail d\'extraction W0 = 2,3 eV est éclairé avec ν = 1×10^15 Hz. Calculer l\'énergie cinétique maximale Ec.'],
      ['معدن عمل استخراجه W0 = 2,3 eV يضاء بتواتر ν = 1×10^15 Hz. احسب Ec'], ['A metal with work function W0 = 2.3 eV is lit at ν = 1e15 Hz. Find the maximum kinetic energy Ec.']),
  _sci('nuclear', 'phys.nuclear', 'Radioactivité et réactions nucléaires', 'النشاط الإشعاعي والتفاعلات النووية', 'Radioactivity and nuclear reactions',
      ['La demi-vie du radon est t1/2 = 3,8 jours. Calculer la constante radioactive λ.'],
      ['عمر النصف للرادون t1/2 = 3,8 jours. احسب الثابت الإشعاعي λ'], ['Radon has a half-life t1/2 = 3.8 days. Find the decay constant λ.']),
  _sci('chemistry', 'phys.chemistry', 'Quantité de matière et concentration', 'كمية المادة والتركيز', 'Amount of substance and concentration',
      ['Calculer la quantité de matière contenue dans m = 9 g d\'eau, M = 18 g/mol.'],
      ['احسب كمية المادة في m = 9 g من الماء علما أن M = 18 g/mol'], ['Find the amount of substance in m = 9 g of water, M = 18 g/mol.']),
  _sci('organic', 'lesson:organic', 'Alcools, esters, amides', 'الكحولات والإسترات والأميدات', 'Alcohols, esters, amides',
      ['Expliquer l\'estérification'], ['اشرح الأسترة'], ['Explain esterification']),
  _sci('acids', 'phys.acids', 'Acides, bases et pH', 'الأحماض والأسس و pH', 'Acids, bases and pH',
      ['Calculer le pH d\'une solution d\'acide chlorhydrique de concentration C = 0,01 mol/L.', 'On dose Va = 20 mL d\'acide par Cb = 0,1 mol/L. L\'équivalence est obtenue pour VbE = 12 mL. Calculer Ca.'],
      ['احسب pH محلول حمض كلور الماء تركيزه C = 0,01 mol/L'], ['Find the pH of a hydrochloric acid solution with C = 0.01 mol/L.']),
];

final naturalSciences = [
  _sci('reproduction', 'lesson:reproduction', 'Reproduction des mammifères', 'التكاثر عند الثدييات', 'Reproduction in mammals',
      ['Explique-moi le cycle sexuel'], ['اشرح لي الدورة الجنسية'], ['Explain the sexual cycle']),
  _sci('genetics', 'genetics', 'Génétique', 'علم الوراثة', 'Genetics',
      ['Croisement Aa x Aa', 'Croisement AaBb x aabb', 'Croisement X^A X^a x X^a Y'], ['التزاوج Aa x Aa', 'التزاوج AaBb x AaBb'], ['Cross Aa x Aa', 'Cross AaBb x AaBb']),
  _sci('nerve', 'lesson:nerve', 'Physiologie nerveuse', 'الفيزيولوجيا العصبية', 'Nerve physiology',
      ['Explique-moi le potentiel d\'action'], ['اشرح لي كمون العمل'], ['Explain the action potential']),
  _sci('geology', 'lesson:geology', 'Géologie de la Mauritanie', 'جيولوجيا موريتانيا', 'Geology of Mauritania',
      ['Explique-moi la géologie de la Mauritanie'], ['اشرح لي جيولوجيا موريتانيا'], ['Explain the geology of Mauritania']),
];

// ---- subjects taught in Arabic: history-geography, Islamic education, philosophy, Arabic -----
// Lessons and multiple-choice questions from the IPN textbooks (`tools/lessons_humanities.py`).

Chapter _txt(String id, String fr, String ar, String en, String askFr, String askAr, String askEn) =>
    Chapter(id, 'lesson:$id', {'fr': fr, 'ar': ar, 'en': en}, {'fr': [askFr], 'ar': [askAr], 'en': [askEn]});

final histGeo = [
  _txt('hist_world', "L'ONU, la guerre froide et le nouvel ordre mondial", 'الأمم المتحدة والحرب الباردة والنظام العالمي الجديد', 'The UN, the Cold War and the new world order', "Explique-moi la guerre froide", 'اشرح لي الحرب الباردة', 'Explain the Cold War'),
  _txt('hist_liberation', 'Les mouvements de libération', 'حركات التحرر', 'Liberation movements', "Explique-moi l'indépendance de la Mauritanie", 'اشرح لي استقلال موريتانيا', "Explain Mauritania's independence"),
  _txt('hist_orgs', 'Ligue arabe, Union africaine, jeunes États', 'جامعة الدول العربية والاتحاد الإفريقي', 'Arab League, African Union, young states', "Explique-moi l'Union africaine", 'اشرح لي الاتحاد الإفريقي', 'Explain the African Union'),
  _txt('hist_civ', 'La civilisation', 'الحضارة: مفهومها ومقوماتها', 'Civilisation', 'Explique-moi la civilisation', 'اشرح لي مفهوم الحضارة', 'Explain civilisation'),
  _txt('geo_nature', 'La Mauritanie : milieu naturel', 'موريتانيا: المظاهر الطبيعية', 'Mauritania: natural environment', 'Explique-moi le climat de la Mauritanie', 'اشرح لي مناخ موريتانيا', "Explain Mauritania's climate"),
  _txt('geo_people', 'Population et villes de Mauritanie', 'السكان والتحضر في موريتانيا', 'Population and towns of Mauritania', "Explique-moi l'urbanisation en Mauritanie", 'اشرح لي التحضر في موريتانيا', 'Explain urbanisation in Mauritania'),
  _txt('geo_economy', 'Les activités économiques de la Mauritanie', 'الأنشطة الاقتصادية في موريتانيا', "Mauritania's economic activities", 'Explique-moi la pêche en Mauritanie', 'اشرح لي الصيد البحري في موريتانيا', 'Explain fishing in Mauritania'),
  _txt('geo_world', 'Monde arabe, Afrique et grandes puissances', 'الوطن العربي وإفريقيا والقوى العظمى', 'Arab world, Africa and great powers', "Explique-moi l'économie chinoise", 'اشرح لي الاقتصاد الصيني', "Explain China's economy"),
  _txt('hg_terms', 'Notions et personnages', 'مفاهيم وشخصيات', 'Notions and people', 'Explique-moi le rideau de fer', 'اشرح لي الستار الحديدي', 'Explain the iron curtain'),
];

final quranChapters = [
  _txt('quran_ahqaf', 'Commentaire : al-Ahqâf', 'التعليق على سورة الأحقاف', 'Commentary: al-Ahqaf', 'Explique-moi la sourate al-Ahqâf', 'اشرح لي سورة الأحقاف', 'Explain Surat al-Ahqaf'),
  _txt('quran_muhammad', 'Commentaire : sourate Muhammad', 'التعليق على سورة محمد', 'Commentary: Surat Muhammad', 'Explique-moi la sourate Muhammad', 'اشرح لي سورة محمد', 'Explain Surat Muhammad'),
];

final islamicEd = [
  _txt('islam_usul', 'Les écoles juridiques et la fatwa', 'المذاهب الفقهية والفتوى', 'Schools of law and the fatwa', 'Explique-moi les quatre écoles', 'اشرح لي المذاهب الأربعة', 'Explain the four schools'),
  _txt('islam_governance', 'Gouvernement et justice', 'الحكم والقضاء في الإسلام', 'Government and justice', 'Explique-moi la choura', 'اشرح لي الشورى', 'Explain shura'),
  _txt('islam_inheritance', 'Les successions (fara\'id)', 'علم الفرائض', 'Inheritance (fara\'id)', 'Explique-moi le \'awl', 'اشرح لي العول', "Explain 'awl"),
];

final _philMethod = _txt('phil_method', "La méthode de l'épreuve", 'منهجية امتحان الفلسفة', 'The exam method', "Explique-moi la méthode de l'épreuve de philosophie", 'اشرح لي منهجية امتحان الفلسفة', 'Explain the philosophy exam method');
final _philLm = _txt('phil_lm', 'Les grands concepts', 'المفاهيم الكبرى', 'Key concepts', "Explique-moi le droit et la force", 'اشرح لي الحق والقوة', 'Explain right and force');
final _philLo = _txt('phil_lo', 'Les grands concepts', 'المفاهيم الكبرى', 'Key concepts', 'Explique-moi la rationalité du kalam', 'اشرح لي العقلانية الكلامية', 'Explain kalam rationality');

final _arLit = _txt('ar_literature', 'La Nahda et les écoles littéraires', 'النهضة وتياراتها الأدبية', 'The Nahda and literary schools', 'Explique-moi la Nahda', 'اشرح لي النهضة الأدبية', 'Explain the Nahda');
final _arGrammar = _txt('ar_grammar', 'Les phrases ayant une fonction', 'الجمل التي لها محل من الإعراب', 'Sentences with a function', 'Explique-moi la phrase qualificative', 'اشرح لي الجملة النعتية', 'Explain the adjectival sentence');
final _arLexis = _txt('ar_lexis', 'Dérivation, synonymie, antonymie', 'الاشتقاق والترادف والتضاد', 'Derivation, synonymy, antonymy', "Explique-moi l'antonymie", 'اشرح لي التضاد', 'Explain antonymy');
final _arRhetoric = _txt('ar_rhetoric', "Image poétique, mètres et vocatif", 'الصورة الشعرية والبحور والنداء', 'Poetic image, metres and vocative', 'Explique-moi la métaphore', 'اشرح لي الاستعارة', 'Explain metaphor');

/// French (FR-7AS-M, séries C and D) and English (ANG-7AS-M, séries C and D), IPN 2025.
final frenchCD = [
  _txt('fr_resume', 'Le résumé de texte', 'تلخيص النص', 'Summarising a text', 'Explique-moi le résumé de texte', 'اشرح لي تلخيص النص', 'Explain how to summarise a text'),
  _txt('fr_discussion', 'La discussion et la dissertation', 'المناقشة والإنشاء', 'Discussion and essay', 'Explique-moi comment rédiger une discussion', 'اشرح لي المناقشة بالفرنسية', 'Explain the French discussion'),
  _txt('fr_connecteurs', 'Les connecteurs', 'أدوات الربط', 'Connectives', 'Explique-moi les connecteurs logiques', 'اشرح لي أدوات الربط', 'Explain French connectives'),
  _txt('fr_ntic', 'Thème 1 : les NTIC', 'المحور 1: التكنولوجيات الحديثة', 'Theme 1: ICT', "Qu'est-ce que la fracture numérique ?", 'ما هي الفجوة الرقمية؟', 'What is the digital divide?'),
  _txt('fr_science', 'Thèmes 2 et 4 : progrès scientifiques et métiers', 'المحوران 2 و 4: التقدم العلمي والمهن', 'Themes 2 and 4: scientific progress and careers', 'Explique le double aspect de la science', 'اشرح الوجه المزدوج للعلم', 'Explain the double face of science'),
  _txt('fr_culture', 'Thème 3 : progrès scientifique et culture', 'المحور 3: التقدم العلمي والثقافة', 'Theme 3: progress and culture', "Qu'est-ce que la culture selon Siegfried ?", 'ما هي الثقافة حسب سيغفريد؟', 'What is culture according to Siegfried?'),
  _txt('fr_litterature', 'Thème 5 : culture littéraire générale', 'المحور 5: الثقافة الأدبية العامة', 'Theme 5: literary culture', "Qu'est-ce que la littérature engagée ?", 'ما هو الأدب الملتزم؟', 'What is committed literature?'),
];
/// Lettres modernes: the C/D chapters plus the four of FR-7AS-LM.
final frenchLM = [
  ...frenchCD,
  _txt('fr_relations', 'Relations internationales', 'العلاقات الدولية', 'International relations', 'Explique-moi la mondialisation', 'اشرح لي العولمة', 'Explain globalisation'),
  _txt('fr_tensions', 'Tensions sociales', 'التوترات الاجتماعية', 'Social tensions', 'Explique-moi le racisme', 'اشرح لي العنصرية', 'Explain racism'),
  _txt('fr_citoyennete', 'Engagement et citoyenneté', 'الالتزام والمواطنة', 'Commitment and citizenship', 'Explique-moi la citoyenneté', 'اشرح لي المواطنة', 'Explain citizenship'),
  _txt('fr_documents', 'Documents pratiques : demande, CV, lettre de motivation', 'الوثائق العملية: الطلب والسيرة الذاتية ورسالة التحفيز', 'Practical documents: request, CV, cover letter', 'Explique-moi la lettre de motivation', 'اشرح لي رسالة التحفيز', 'Explain the cover letter'),
];
final englishCD = [
  _txt('en_causative', 'Unit 1: Digital revolution — the causative', 'الوحدة 1: صيغة التسبيب', 'Unit 1: Digital revolution — the causative', 'Explique la forme causative en anglais', 'اشرح صيغة التسبيب في الإنجليزية', 'Explain the causative'),
  _txt('en_linking', 'Unit 1: Writing — coordinating conjunctions', 'الوحدة 1: أدوات العطف', 'Unit 1: Writing — coordinating conjunctions', 'Explique FANBOYS', 'اشرح أدوات العطف FANBOYS', 'Explain FANBOYS'),
  _txt('en_opinion', 'Units 2 and 7: opinions, agreeing, disagreeing', 'الوحدتان 2 و 7: الرأي والموافقة والمعارضة', 'Units 2 and 7: opinions, agreeing, disagreeing', 'Explique-moi comment donner son avis en anglais', 'اشرح لي كيف أبدي رأيي بالإنجليزية', 'Explain how to give an opinion in English'),
  _txt('en_process', 'Unit 3: Environment — sequences, imperatives, passive', 'الوحدة 3: الترتيب والأمر والمبني للمجهول', 'Unit 3: Environment — sequences, imperatives, passive', 'Explique la voix passive en anglais', 'اشرح المبني للمجهول في الإنجليزية', 'Explain the passive voice'),
  _txt('en_reported', 'Unit 4: A secretary — reported speech', 'الوحدة 4: الكلام المنقول', 'Unit 4: A secretary — reported speech', 'Explique le discours rapporté en anglais', 'اشرح الكلام المنقول في الإنجليزية', 'Explain reported speech'),
  _txt('en_tags', 'Unit 5: Mining equipment — question tags', 'الوحدة 5: أسئلة التأكيد', 'Unit 5: Mining equipment — question tags', 'Explique les question tags', 'اشرح أسئلة التأكيد question tags', 'Explain question tags'),
  _txt('en_wishes', 'Unit 6: Dreams — hope, wish, would like', 'الوحدة 6: hope و wish', 'Unit 6: Dreams — hope, wish, would like', 'Explique-moi hope et wish', 'اشرح لي hope و wish', 'Explain hope and wish'),
  _txt('en_preferences', "Unit 7: Students' choices — preferences", 'الوحدة 7: التفضيلات', "Unit 7: Students' choices — preferences", 'Explique-moi would rather', 'اشرح لي would rather', 'Explain would rather'),
  _txt('en_modals', 'Unit 8: Technology and jobs — modal verbs', 'الوحدة 8: الأفعال الناقصة', 'Unit 8: Technology and jobs — modal verbs', 'Explique les verbes modaux', 'اشرح الأفعال الناقصة في الإنجليزية', 'Explain modal verbs'),
];

/// Every chapter of the subjects taught in Arabic.
final humanities = [...histGeo, ...quranChapters, ...islamicEd, _philMethod, _philLm, _philLo, _arLit, _arGrammar, _arLexis, _arRhetoric, ...frenchLM, ...englishCD];

/// The subjects the app teaches for a series, as in the IPN 7AS textbooks: the literary series
/// have no physics-chemistry book and Lettres modernes no natural-sciences one; history-
/// geography and philosophy are for the literary series.
List<String> subjectsFor(String series) => switch (series) {
      'LM' => ['math', 'arabic', 'islamic', 'histgeo', 'philo', 'french'],
      // Lettres originales: Islamic law and Qur'an commentary are two exams (one book).
      'LO' => ['math', 'sn', 'arabic', 'tashri', 'tafsir', 'histgeo', 'philo'],
      _ => ['math', 'pc', 'sn', 'arabic', 'islamic', 'french', 'english'],
    };

/// The chapters of a subject (`math`, `pc`, `sn`) for a series.
List<Chapter> chaptersFor(String series, String subject) => switch (subject) {
      'pc' => physicsChemistry,
      'histgeo' => histGeo,
      'islamic' => [...quranChapters, ...islamicEd],
      'tashri' => islamicEd,
      'tafsir' => quranChapters,
      'french' => series == 'LM' ? frenchLM : frenchCD,
      'english' => englishCD,
      'philo' => [_philMethod, series == 'LO' ? _philLo : _philLm],
      // The bac asks every series to parse sentences ("إعراب جمل"); lexis is in the C/D book,
      // the poetic image, metres and the vocative in the literary one.
      'arabic' => series == 'C' || series == 'D' ? [_arLit, _arGrammar, _arLexis] : [_arLit, _arGrammar, _arRhetoric],
      // Lettres originales: the IPN book has reproduction and genetics only.
      'sn' => series == 'LO' ? naturalSciences.where((c) => c.id == 'reproduction' || c.id == 'genetics').toList() : naturalSciences,
      _ => switch (series) { 'D' => seriesD, 'LM' => seriesLM, 'LO' => seriesLO, _ => seriesC },
    };

/// Every chapter of a series, all subjects.
List<Chapter> allChapters(String series) => [for (final s in subjectsFor(series)) ...chaptersFor(series, s)];

/// The language each subject is taught and examined in, per series, as in the IPN 7AS
/// textbooks (koutoubi.mr): the sciences in French for C, D and Lettres modernes, in Arabic
/// for Lettres originales; Arabic and Islamic education in Arabic for every series; history-
/// geography and philosophy in Arabic for the literary series; each language in itself.
/// Lessons, exercises and quizzes use it; explanations, solution steps and the chat use the
/// student's own language. The app teaches math, pc and sn so far.
const _always = {'arabic': 'ar', 'islamic': 'ar', 'french': 'fr', 'english': 'en'};
const teachingLang = <String, Map<String, String>>{
  'C': {..._always, 'math': 'fr', 'pc': 'fr', 'sn': 'fr'},
  'D': {..._always, 'math': 'fr', 'pc': 'fr', 'sn': 'fr'},
  'LM': {..._always, 'math': 'fr', 'histgeo': 'ar', 'philo': 'ar'},
  'LO': {..._always, 'math': 'ar', 'sn': 'ar', 'histgeo': 'ar', 'philo': 'ar'},
};

/// The subject of a chapter id or quiz family.
String subjectOf(String idOrFamily) {
  bool inList(List<Chapter> l) => l.any((c) => c.id == idOrFamily || c.quiz == idOrFamily);
  if (inList(physicsChemistry)) return 'pc';
  if (inList(naturalSciences)) return 'sn';
  if (inList(histGeo)) return 'histgeo';
  if (inList(islamicEd) || inList(quranChapters)) return 'islamic';
  if (inList([_philMethod, _philLm, _philLo])) return 'philo';
  if (inList([_arLit, _arGrammar, _arLexis, _arRhetoric])) return 'arabic';
  if (inList(frenchLM)) return 'french';
  if (inList(englishCD)) return 'english';
  return 'math';
}

String teachLangOf(String idOrFamily, String series) => teachingLang[series]?[subjectOf(idOrFamily)] ?? 'fr';

/// A chapter's name as the syllabus writes it: in the subject's language, whatever the app's.
String chapterName(Chapter c, String series) => c.name(teachLangOf(c.id, series));
