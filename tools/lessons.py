#!/usr/bin/env python3
"""Lessons of the guided roadmap → app/assets/lessons.json.

Each lesson: an explanation, a simpler one (when the student did not understand), worked
examples and exercises given as engine commands. The script runs every command through the
engine and stops if one fails, so the app never shows a broken example.

    python3 tools/lessons.py
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
MATHE = ROOT / "core" / "target" / "release" / "mathe"


def L(fr, ar, en):
    return {"fr": fr, "ar": ar, "en": en}


def lesson(id, title, explain, simpler, examples, exercises):
    return {"id": id, "title": title, "explain": explain, "simpler": simpler, "examples": examples, "exercises": exercises}


LESSONS = {
    "functions": [
        lesson("limits", L("Limites et formes indéterminées", "النهايات وحالات عدم التعيين", "Limits and indeterminate forms"),
            L("La limite de f en a, c'est la valeur dont f(x) s'approche quand x s'approche de a. On calcule d'abord la limite de chaque morceau (somme, produit, quotient). Si on tombe sur ∞ - ∞, 0 × ∞, ∞/∞ ou 0/0, c'est une forme indéterminée : il faut transformer l'expression. À l'infini, un polynôme se comporte comme son terme de plus haut degré ; en un point, on factorise par (x - a) ; avec eˣ et ln x, on utilise les croissances comparées : eˣ l'emporte sur xⁿ, qui l'emporte sur ln x.",
              "النهاية عند a هي القيمة التي تقترب منها f(x) عندما يقترب x من a. نحسب أولا نهاية كل جزء (مجموع، جداء، خارج قسمة). إذا حصلنا على ∞ - ∞ أو 0 × ∞ أو ∞/∞ أو 0/0 فهي حالة عدم تعيين: يجب تحويل العبارة. عند اللانهاية تتصرف كثيرة الحدود مثل حدها الأعلى درجة؛ عند نقطة نحلل بالعامل (x - a)؛ ومع eˣ و ln x نستعمل التزايد المقارن: eˣ تتغلب على xⁿ التي تتغلب على ln x.",
              "The limit of f at a is the value f(x) gets close to as x gets close to a. First take the limit of each piece (sum, product, quotient). If you get ∞ - ∞, 0 × ∞, ∞/∞ or 0/0, it is an indeterminate form: rewrite the expression. At infinity a polynomial behaves like its highest-degree term; at a point, factor by (x - a); with eˣ and ln x, use comparative growth: eˣ beats xⁿ, which beats ln x."),
            L("Imagine que tu marches vers une porte : la limite, c'est la porte, même si tu ne la touches jamais. Pour (x² - 1)/(x - 1) en 1, on obtient 0/0 : on ne sait pas encore. Mais x² - 1 = (x - 1)(x + 1), donc après simplification f(x) = x + 1, qui tend vers 2. Retiens : 0/0 en un point → factoriser ; ∞/∞ à l'infini → garder les termes les plus forts.",
              "تخيل أنك تمشي نحو باب: النهاية هي الباب حتى لو لم تلمسه. بالنسبة لـ (x² - 1)/(x - 1) عند 1 نحصل على 0/0: لا نعرف بعد. لكن x² - 1 = (x - 1)(x + 1)، إذن بعد الاختزال f(x) = x + 1 التي تؤول إلى 2. تذكر: 0/0 عند نقطة → نحلل؛ ∞/∞ عند اللانهاية → نحتفظ بالحدود الأقوى.",
              "Picture walking towards a door: the limit is the door, even if you never touch it. For (x² - 1)/(x - 1) at 1 you get 0/0: not decided yet. But x² - 1 = (x - 1)(x + 1), so after simplifying f(x) = x + 1, which tends to 2. Remember: 0/0 at a point → factor; ∞/∞ at infinity → keep the strongest terms."),
            ["limit (x^2-1)/(x-1) at 1", "limit (2x^2+1)/(x^2-3) at +inf", "limit x e^(-x) at +inf"],
            ["limit (x^2-4)/(x-2) at 2", "limit (3x^2+1)/(x^2+2) at +inf", "limit (2x+1)/(x-3) at 3+"]),
        lesson("derivatives", L("Dérivées", "المشتقات", "Derivatives"),
            L("La dérivée f'(x) mesure la pente de la courbe au point d'abscisse x. Les règles à connaître : (xⁿ)' = n·xⁿ⁻¹ ; (u + v)' = u' + v' ; (uv)' = u'v + uv' ; (u/v)' = (u'v - uv')/v² ; (eᵘ)' = u'eᵘ ; (ln u)' = u'/u ; (√u)' = u'/(2√u). La tangente au point d'abscisse a a pour équation y = f'(a)(x - a) + f(a).",
              "المشتقة f'(x) تقيس ميل المنحنى عند النقطة ذات الفاصلة x. القواعد الأساسية: (xⁿ)' = n·xⁿ⁻¹ ؛ (u + v)' = u' + v' ؛ (uv)' = u'v + uv' ؛ (u/v)' = (u'v - uv')/v² ؛ (eᵘ)' = u'eᵘ ؛ (ln u)' = u'/u ؛ (√u)' = u'/(2√u). معادلة المماس عند النقطة ذات الفاصلة a هي y = f'(a)(x - a) + f(a).",
              "The derivative f'(x) measures the slope of the curve at x. The rules: (xⁿ)' = n·xⁿ⁻¹; (u + v)' = u' + v'; (uv)' = u'v + uv'; (u/v)' = (u'v - uv')/v²; (eᵘ)' = u'eᵘ; (ln u)' = u'/u; (√u)' = u'/(2√u). The tangent at x = a is y = f'(a)(x - a) + f(a)."),
            L("Pense à une route en montagne : la dérivée, c'est la raideur de la route à l'endroit où tu es. Si f'(x) > 0 la route monte, si f'(x) < 0 elle descend. Pour dériver, découpe la fonction : est-ce une somme ? un produit ? une composée comme e^(2x) ? Puis applique la règle de chaque morceau.",
              "فكر في طريق جبلي: المشتقة هي انحدار الطريق في المكان الذي أنت فيه. إذا كان f'(x) > 0 فالطريق صاعد، وإذا كان f'(x) < 0 فهو نازل. للاشتقاق، جزئ الدالة: هل هي مجموع؟ جداء؟ دالة مركبة مثل e^(2x)؟ ثم طبق قاعدة كل جزء.",
              "Think of a mountain road: the derivative is how steep the road is where you stand. If f'(x) > 0 the road goes up, if f'(x) < 0 it goes down. To differentiate, cut the function into pieces: a sum? a product? a composition like e^(2x)? Then apply each piece's rule."),
            ["derive x^2 ln x", "derive (2x+1)/(x-3)", "tangent x^2 ln x at 1"],
            ["derive 3x^2 - 2x + 1", "derive x e^x", "derive ln(x^2 + 1)", "tangent x^3 - 3x at 2"]),
    ],
    "study": [
        lesson("study", L("Étudier une fonction", "دراسة دالة", "Studying a function"),
            L("Le plan d'une étude de fonction au bac : 1) l'ensemble de définition D ; 2) les limites aux bornes de D et les asymptotes (verticale si la limite est infinie en un point, horizontale si la limite est finie à l'infini, oblique si f(x) - (ax + b) → 0) ; 3) la dérivée et son signe ; 4) le tableau de variations ; 5) les extremums (là où f' s'annule en changeant de signe) ; 6) la courbe.",
              "خطة دراسة دالة في الباكالوريا: 1) مجموعة التعريف D ؛ 2) النهايات عند أطراف D والمقاربات (عمودي إذا كانت النهاية لانهائية عند نقطة، أفقي إذا كانت النهاية منتهية عند اللانهاية، مائل إذا كان f(x) - (ax + b) → 0) ؛ 3) المشتقة وإشارتها ؛ 4) جدول التغيرات ؛ 5) القيم الحدية (حيث تنعدم f' مع تغير الإشارة) ؛ 6) المنحنى.",
              "The plan of a function study for the bac: 1) the domain D; 2) the limits at the ends of D and the asymptotes (vertical if the limit is infinite at a point, horizontal if it is finite at infinity, oblique if f(x) - (ax + b) → 0); 3) the derivative and its sign; 4) the variation table; 5) the extrema (where f' vanishes and changes sign); 6) the curve."),
            L("Une étude de fonction, c'est raconter l'histoire de la courbe de gauche à droite : où elle commence (limite en -∞ ou au bord de D), où elle monte (f' > 0), où elle redescend (f' < 0), ses sommets (maximums) et ses creux (minimums), et où elle finit. Le tableau de variations est le résumé de cette histoire.",
              "دراسة الدالة هي سرد قصة المنحنى من اليسار إلى اليمين: أين يبدأ (النهاية عند -∞ أو عند طرف D)، أين يصعد (f' > 0)، أين ينزل (f' < 0)، قممه (القيم العظمى) ووديانه (القيم الصغرى)، وأين ينتهي. جدول التغيرات هو ملخص هذه القصة.",
              "A function study tells the story of the curve from left to right: where it starts (limit at -∞ or at the edge of D), where it goes up (f' > 0), where it comes down (f' < 0), its peaks (maxima) and valleys (minima), and where it ends. The variation table is the summary of that story."),
            ["study x^3 - 3x + 1", "study (x^2+1)/(x-1)", "study x ln x"],
            ["derive x^3 - 3x + 1", "derive (x^2+1)/(x-1)", "tangent x ln x at 1"]),
    ],
    "lnexp": [
        lesson("lnexp", L("Logarithme et exponentielle", "اللوغاريتم والأسية", "Logarithm and exponential"),
            L("ln est définie sur ]0 ; +∞[, croissante, avec ln 1 = 0, ln e = 1, ln(ab) = ln a + ln b. L'exponentielle est sa réciproque : eˣ > 0 pour tout x, e^(ln x) = x, ln(eˣ) = x. Pour résoudre : ln u = ln v ⇔ u = v (avec u, v > 0) ; eᵘ = eᵛ ⇔ u = v. Pour e^(2x) - 3eˣ + 2 = 0, on pose X = eˣ et on résout X² - 3X + 2 = 0 en gardant X > 0.",
              "الدالة ln معرفة على ]0 ; +∞[، متزايدة، مع ln 1 = 0 و ln e = 1 و ln(ab) = ln a + ln b. الدالة الأسية هي دالتها العكسية: eˣ > 0 من أجل كل x، e^(ln x) = x، ln(eˣ) = x. للحل: ln u = ln v ⇔ u = v (مع u, v > 0) ؛ eᵘ = eᵛ ⇔ u = v. بالنسبة لـ e^(2x) - 3eˣ + 2 = 0 نضع X = eˣ ونحل X² - 3X + 2 = 0 مع الاحتفاظ بـ X > 0.",
              "ln is defined on (0, +∞), increasing, with ln 1 = 0, ln e = 1, ln(ab) = ln a + ln b. The exponential is its inverse: eˣ > 0 for all x, e^(ln x) = x, ln(eˣ) = x. To solve: ln u = ln v ⇔ u = v (with u, v > 0); eᵘ = eᵛ ⇔ u = v. For e^(2x) - 3eˣ + 2 = 0, set X = eˣ and solve X² - 3X + 2 = 0 keeping X > 0."),
            L("ln et exp se « défont » l'une l'autre, comme ouvrir puis fermer une porte. Une équation avec e^(2x) et eˣ cache une équation du second degré : remplace eˣ par X, résous, puis reviens avec x = ln X (seulement si X > 0, car une exponentielle est toujours positive).",
              "ln و exp تلغي إحداهما الأخرى، مثل فتح باب ثم غلقه. معادلة فيها e^(2x) و eˣ تخفي معادلة من الدرجة الثانية: عوض eˣ بـ X، حل، ثم ارجع بـ x = ln X (فقط إذا كان X > 0 لأن الأسية موجبة دائما).",
              "ln and exp undo each other, like opening then closing a door. An equation with e^(2x) and eˣ hides a quadratic: replace eˣ by X, solve, then go back with x = ln X (only if X > 0, since an exponential is always positive)."),
            ["solve e^(2x) - 3e^x + 2 = 0", "solve ln(x) = 2", "solve ln(x) > 1"],
            ["solve ln(x) = 3", "solve e^(2x) - 5e^x + 6 = 0", "limit ln(x)/x at +inf"]),
    ],
    "sequences": [
        lesson("sequences", L("Suites arithmétiques et géométriques", "المتتاليات الحسابية والهندسية", "Arithmetic and geometric sequences"),
            L("Une suite arithmétique ajoute toujours la même raison r : uₙ = u₀ + nr. Une suite géométrique multiplie toujours par la même raison q : uₙ = u₀·qⁿ. Pour uₙ₊₁ = a·uₙ + b (a ≠ 1), on cherche le point fixe l = b/(1 - a) ; la suite vₙ = uₙ - l est géométrique de raison a, d'où uₙ = (u₀ - l)aⁿ + l. Si |a| < 1, uₙ tend vers l.",
              "المتتالية الحسابية تضيف دائما نفس الأساس r: uₙ = u₀ + nr. المتتالية الهندسية تضرب دائما في نفس الأساس q: uₙ = u₀·qⁿ. بالنسبة لـ uₙ₊₁ = a·uₙ + b (a ≠ 1) نبحث عن النقطة الصامدة l = b/(1 - a)؛ المتتالية vₙ = uₙ - l هندسية أساسها a، ومنه uₙ = (u₀ - l)aⁿ + l. إذا كان |a| < 1 فإن uₙ تؤول إلى l.",
              "An arithmetic sequence always adds the same difference r: uₙ = u₀ + nr. A geometric sequence always multiplies by the same ratio q: uₙ = u₀·qⁿ. For uₙ₊₁ = a·uₙ + b (a ≠ 1), find the fixed point l = b/(1 - a); vₙ = uₙ - l is geometric with ratio a, so uₙ = (u₀ - l)aⁿ + l. If |a| < 1, uₙ tends to l."),
            L("Arithmétique : comme une épargne où l'on ajoute 100 chaque mois. Géométrique : comme un prix qui augmente de 10 % chaque année (on multiplie par 1,1). Pour uₙ₊₁ = 0,5uₙ + 3 : la suite se rapproche de 6, car 6 = 0,5 × 6 + 3. On mesure l'écart à 6, et cet écart est divisé par 2 à chaque étape.",
              "حسابية: مثل ادخار نضيف إليه 100 كل شهر. هندسية: مثل سعر يزيد 10% كل سنة (نضرب في 1,1). بالنسبة لـ uₙ₊₁ = 0,5uₙ + 3: المتتالية تقترب من 6 لأن 6 = 0,5 × 6 + 3. نقيس البعد عن 6، وهذا البعد يقسم على 2 في كل مرحلة.",
              "Arithmetic: like savings where you add 100 every month. Geometric: like a price rising 10% a year (multiply by 1.1). For uₙ₊₁ = 0.5uₙ + 3: the sequence gets closer to 6, because 6 = 0.5 × 6 + 3. Measure the gap to 6: it is halved at each step."),
            ["recur 0.5u + 3 ; 2", "recur u + 4 ; 1", "sum 2k + 1 from 0 to n"],
            ["recur 0.5u + 3 ; 2", "recur 3u ; 2", "sum 3·2^k from 0 to n", "sequence (2n+1)/(n+1)"]),
    ],
    "integrals": [
        lesson("primitives", L("Primitives", "الدوال الأصلية", "Antiderivatives"),
            L("F est une primitive de f si F' = f. Les primitives de base : xⁿ → xⁿ⁺¹/(n + 1) ; 1/x → ln|x| ; eˣ → eˣ ; cos x → sin x ; sin x → -cos x. Les formes à reconnaître : u'·uⁿ → uⁿ⁺¹/(n + 1) ; u'/u → ln|u| ; u'·eᵘ → eᵘ ; u'/√u → 2√u. Pour un produit comme x·eˣ, on intègre par parties : ∫u·v' = u·v - ∫u'·v.",
              "F دالة أصلية لـ f إذا كان F' = f. الدوال الأصلية الأساسية: xⁿ → xⁿ⁺¹/(n + 1) ؛ 1/x → ln|x| ؛ eˣ → eˣ ؛ cos x → sin x ؛ sin x → -cos x. الأشكال التي يجب التعرف عليها: u'·uⁿ → uⁿ⁺¹/(n + 1) ؛ u'/u → ln|u| ؛ u'·eᵘ → eᵘ ؛ u'/√u → 2√u. بالنسبة لجداء مثل x·eˣ نستعمل التكامل بالتجزئة: ∫u·v' = u·v - ∫u'·v.",
              "F is an antiderivative of f if F' = f. Basic ones: xⁿ → xⁿ⁺¹/(n + 1); 1/x → ln|x|; eˣ → eˣ; cos x → sin x; sin x → -cos x. Forms to recognize: u'·uⁿ → uⁿ⁺¹/(n + 1); u'/u → ln|u|; u'·eᵘ → eᵘ; u'/√u → 2√u. For a product like x·eˣ, integrate by parts: ∫u·v' = u·v - ∫u'·v."),
            L("Chercher une primitive, c'est faire la dérivation à l'envers : quelle fonction, une fois dérivée, donne f ? Pour 2x/(x² + 1), remarque que 2x est la dérivée de x² + 1 : c'est la forme u'/u, donc la primitive est ln(x² + 1). Vérifie toujours en dérivant ton résultat.",
              "البحث عن دالة أصلية هو الاشتقاق بالعكس: ما الدالة التي مشتقتها f؟ بالنسبة لـ 2x/(x² + 1) لاحظ أن 2x هي مشتقة x² + 1: هذا هو الشكل u'/u، إذن الدالة الأصلية هي ln(x² + 1). تحقق دائما باشتقاق نتيجتك.",
              "Finding an antiderivative is differentiating backwards: which function, once differentiated, gives f? For 2x/(x² + 1), notice 2x is the derivative of x² + 1: it is the form u'/u, so the antiderivative is ln(x² + 1). Always check by differentiating your result."),
            ["primitive 2x/(x^2+1)", "primitive x e^x", "primitive e^(2x+1)"],
            ["primitive 3x^2 - 2x + 5", "primitive cos(3x)", "primitive x e^(x^2)"]),
        lesson("integrals", L("Intégrales et aires", "التكاملات والمساحات", "Integrals and areas"),
            L("∫ₐᵇ f(x) dx = F(b) - F(a), où F est une primitive de f. Si f ≥ 0 sur [a ; b], l'intégrale est l'aire entre la courbe et l'axe des abscisses. Si f change de signe, l'aire est la somme des valeurs absolues des intégrales sur chaque morceau. La valeur moyenne de f sur [a ; b] est (1/(b - a))·∫ₐᵇ f.",
              "∫ₐᵇ f(x) dx = F(b) - F(a) حيث F دالة أصلية لـ f. إذا كان f ≥ 0 على [a ; b] فالتكامل هو المساحة بين المنحنى ومحور الفواصل. إذا غيرت f إشارتها فالمساحة هي مجموع القيم المطلقة للتكاملات على كل جزء. القيمة المتوسطة لـ f على [a ; b] هي (1/(b - a))·∫ₐᵇ f.",
              "∫ₐᵇ f(x) dx = F(b) - F(a), where F is an antiderivative of f. If f ≥ 0 on [a, b], the integral is the area between the curve and the x-axis. If f changes sign, the area is the sum of the absolute values of the integrals on each piece. The mean value of f on [a, b] is (1/(b - a))·∫ₐᵇ f."),
            L("L'intégrale additionne des tranches très fines de hauteur f(x) : c'est une aire « avec signe ». Au-dessus de l'axe elle compte en positif, en dessous en négatif. Pour une aire vraie, on découpe là où la courbe traverse l'axe.",
              "التكامل يجمع شرائح رقيقة جدا ارتفاعها f(x): إنه مساحة «بإشارة». فوق المحور تحسب موجبة وتحته سالبة. للحصول على المساحة الحقيقية نقطع عند النقط التي يقطع فيها المنحنى المحور.",
              "The integral adds very thin slices of height f(x): it is a signed area. Above the axis it counts as positive, below as negative. For a true area, cut where the curve crosses the axis."),
            ["integral x e^x from 0 to 1", "area x^2 - 1 from 0 to 2", "mean x^2 from 0 to 3"],
            ["integral 2x + 1 from 0 to 2", "integral 1/x from 1 to e", "integral 3x^2 from 0 to 2"]),
    ],
    "ode": [
        lesson("ode", L("Équations différentielles", "المعادلات التفاضلية", "Differential equations"),
            L("y' = ay + b (a ≠ 0) : les solutions sont y = C·e^(ax) - b/a. y'' + ω²y = 0 : y = A cos(ωx) + B sin(ωx). y'' + py' + qy = 0 : on résout l'équation caractéristique r² + pr + q = 0 ; Δ > 0 : y = Ae^(r₁x) + Be^(r₂x) ; Δ = 0 : y = (A + Bx)e^(rx) ; Δ < 0 (r = α ± iβ) : y = e^(αx)(A cos βx + B sin βx). Les conditions initiales donnent A et B.",
              "y' = ay + b (a ≠ 0): الحلول هي y = C·e^(ax) - b/a. y'' + ω²y = 0: y = A cos(ωx) + B sin(ωx). y'' + py' + qy = 0: نحل المعادلة المميزة r² + pr + q = 0 ؛ Δ > 0: y = Ae^(r₁x) + Be^(r₂x) ؛ Δ = 0: y = (A + Bx)e^(rx) ؛ Δ < 0 (r = α ± iβ): y = e^(αx)(A cos βx + B sin βx). الشروط الابتدائية تعطي A و B.",
              "y' = ay + b (a ≠ 0): the solutions are y = C·e^(ax) - b/a. y'' + ω²y = 0: y = A cos(ωx) + B sin(ωx). y'' + py' + qy = 0: solve the characteristic equation r² + pr + q = 0; Δ > 0: y = Ae^(r₁x) + Be^(r₂x); Δ = 0: y = (A + Bx)e^(rx); Δ < 0 (r = α ± iβ): y = e^(αx)(A cos βx + B sin βx). Initial conditions give A and B."),
            L("Une équation différentielle décrit comment une quantité change : y' = 2y veut dire « elle grandit proportionnellement à elle-même », comme une population, d'où une exponentielle. y'' + 4y = 0 décrit une oscillation, comme un ressort, d'où cos et sin.",
              "المعادلة التفاضلية تصف كيف تتغير كمية: y' = 2y تعني «تزداد بالتناسب مع نفسها» مثل عدد السكان، ومنه دالة أسية. و y'' + 4y = 0 تصف اهتزازا مثل النابض، ومنه cos و sin.",
              "A differential equation describes how a quantity changes: y' = 2y means it grows in proportion to itself, like a population, hence an exponential. y'' + 4y = 0 describes an oscillation, like a spring, hence cos and sin."),
            ["ode y' = 2y + 3", "ode y'' + 4y = 0 ; y(0) = 1 ; y'(0) = 2", "ode y'' - 3y' + 2y = 0"],
            ["ode y' = 2y + 3", "ode y' + y = 0 ; y(0) = 2", "ode y'' + 4y = 0 ; y(0) = 1 ; y'(0) = 2"]),
    ],
    "complex": [
        lesson("forms", L("Formes d'un nombre complexe", "أشكال العدد المركب", "Forms of a complex number"),
            L("z = a + ib (forme algébrique). Son module |z| = √(a² + b²) est sa distance à l'origine ; un argument θ vérifie cos θ = a/|z| et sin θ = b/|z|. Forme trigonométrique : z = |z|(cos θ + i sin θ) ; forme exponentielle : z = |z|e^(iθ). Pour multiplier, on multiplie les modules et on additionne les arguments.",
              "z = a + ib (الشكل الجبري). طويلته |z| = √(a² + b²) هي بعده عن المبدأ؛ والعمدة θ تحقق cos θ = a/|z| و sin θ = b/|z|. الشكل المثلثي: z = |z|(cos θ + i sin θ) ؛ الشكل الأسي: z = |z|e^(iθ). للضرب نضرب الطويلات ونجمع العمدات.",
              "z = a + ib (algebraic form). Its modulus |z| = √(a² + b²) is its distance to the origin; an argument θ satisfies cos θ = a/|z| and sin θ = b/|z|. Trigonometric form: z = |z|(cos θ + i sin θ); exponential form: z = |z|e^(iθ). To multiply, multiply the moduli and add the arguments."),
            L("Un nombre complexe est un point du plan. Le module, c'est « à quelle distance », l'argument c'est « dans quelle direction ». 1 + i est à la distance √2, dans la direction 45° (π/4).",
              "العدد المركب نقطة في المستوي. الطويلة هي «على أي بعد» والعمدة هي «في أي اتجاه». العدد 1 + i على بعد √2 في الاتجاه 45° (π/4).",
              "A complex number is a point of the plane. The modulus is 'how far', the argument is 'in which direction'. 1 + i is at distance √2, in the direction 45° (π/4)."),
            ["complex 1 + i", "complex √3 + i", "complex (1+i)/(1-i)"],
            ["complex 1 + i", "complex 1 - i", "complex -1 + i√3"]),
        lesson("cequations", L("Équations dans ℂ", "المعادلات في ℂ", "Equations in ℂ"),
            L("Pour az² + bz + c = 0 à coefficients réels : si Δ < 0, les solutions sont (-b ± i√(-Δ))/(2a), conjuguées. À coefficients complexes, on cherche δ tel que δ² = Δ (en résolvant x² - y² = Re Δ, 2xy = Im Δ, x² + y² = |Δ|). Pour une équation de degré 3, on cherche une racine évidente r, on factorise par (z - r), puis on résout le second degré. zⁿ = w a n solutions, régulièrement réparties sur un cercle.",
              "بالنسبة لـ az² + bz + c = 0 بمعاملات حقيقية: إذا كان Δ < 0 فالحلول هي (-b ± i√(-Δ))/(2a) مترافقة. بمعاملات مركبة نبحث عن δ بحيث δ² = Δ (بحل x² - y² = Re Δ و 2xy = Im Δ و x² + y² = |Δ|). في الدرجة الثالثة نبحث عن جذر بديهي r ونحلل بـ (z - r) ثم نحل معادلة الدرجة الثانية. للمعادلة zⁿ = w عدد n من الحلول موزعة بانتظام على دائرة.",
              "For az² + bz + c = 0 with real coefficients: if Δ < 0, the solutions are (-b ± i√(-Δ))/(2a), conjugate. With complex coefficients, find δ with δ² = Δ (solve x² - y² = Re Δ, 2xy = Im Δ, x² + y² = |Δ|). For degree 3, find an obvious root r, factor by (z - r), then solve the quadratic. zⁿ = w has n solutions, evenly spread on a circle."),
            L("Dans ℂ, un discriminant négatif n'est plus un problème : √(-16) = 4i. Donc z² - 2z + 5 = 0 a deux solutions, 1 - 2i et 1 + 2i, symétriques par rapport à l'axe réel.",
              "في ℂ لم يعد المميز السالب مشكلة: √(-16) = 4i. إذن z² - 2z + 5 = 0 لها حلان 1 - 2i و 1 + 2i متناظران بالنسبة للمحور الحقيقي.",
              "In ℂ a negative discriminant is no longer a problem: √(-16) = 4i. So z² - 2z + 5 = 0 has two solutions, 1 - 2i and 1 + 2i, symmetric about the real axis."),
            ["solvec z^2 - 2z + 5 = 0", "solvec z^3 = 8", "solvec z^2 - (1+i)z + i = 0"],
            ["solvec z^2 - 2z + 5 = 0", "solvec z^2 + 4z + 13 = 0", "solvec z^2 + 9 = 0"]),
    ],
    "transformations": [
        lesson("transformations", L("Transformations du plan", "تحويلات المستوي", "Plane transformations"),
            L("L'écriture complexe z' = az + b décrit une similitude directe : si a = 1, c'est une translation de vecteur d'affixe b ; si a est réel (≠ 1), une homothétie de rapport a ; si |a| = 1, une rotation d'angle arg a ; sinon une similitude de rapport |a| et d'angle arg a. Le centre est le point fixe ω = b/(1 - a). z' = a·z̄ + b décrit une transformation indirecte (réflexion si |a| = 1 et qu'elle a des points fixes).",
              "الكتابة المركبة z' = az + b تصف تشابها مباشرا: إذا كان a = 1 فهو انسحاب شعاعه لاحقته b ؛ إذا كان a حقيقيا (≠ 1) فهو تحاك نسبته a ؛ إذا كان |a| = 1 فهو دوران زاويته arg a ؛ وإلا فهو تشابه نسبته |a| وزاويته arg a. المركز هو النقطة الصامدة ω = b/(1 - a). الكتابة z' = a·z̄ + b تصف تحويلا غير مباشر (تناظرا محوريا إذا كان |a| = 1 وله نقط صامدة).",
              "The complex form z' = az + b describes a direct similarity: if a = 1, a translation by b; if a is real (≠ 1), a homothety of ratio a; if |a| = 1, a rotation of angle arg a; otherwise a similarity of ratio |a| and angle arg a. The centre is the fixed point ω = b/(1 - a). z' = a·z̄ + b describes an indirect map (a reflection if |a| = 1 and it has fixed points)."),
            L("Regarde a : son module dit si la figure grandit (|a| > 1), rétrécit (|a| < 1) ou garde sa taille (|a| = 1) ; son argument dit de combien elle tourne. Le centre, c'est le seul point qui ne bouge pas.",
              "انظر إلى a: طويلته تقول هل الشكل يكبر (|a| > 1) أو يصغر (|a| < 1) أو يحافظ على حجمه (|a| = 1)؛ وعمدته تقول بكم يدور. المركز هو النقطة الوحيدة التي لا تتحرك.",
              "Look at a: its modulus says whether the figure grows (|a| > 1), shrinks (|a| < 1) or keeps its size (|a| = 1); its argument says how much it turns. The centre is the only point that does not move."),
            ["transform (1+i)z + 2", "transform iz + 1", "similarity 1 -> i ; i -> -1"],
            ["transform 2z - 1", "transform iz + 1", "transform z + 3 - i"]),
    ],
    "arithmetic": [
        lesson("gcd", L("PGCD, Bézout et équations diophantiennes", "القاسم المشترك الأكبر وبيزو والمعادلات الديوفانتية", "gcd, Bézout and Diophantine equations"),
            L("L'algorithme d'Euclide : on divise a par b, puis b par le reste, et ainsi de suite ; le dernier reste non nul est PGCD(a ; b). Bézout : il existe u et v entiers tels que au + bv = PGCD(a ; b) (on les obtient en remontant les divisions). L'équation ax + by = c a des solutions entières si et seulement si PGCD(a ; b) divise c ; on trouve une solution particulière, puis toutes les solutions grâce au théorème de Gauss.",
              "خوارزمية إقليدس: نقسم a على b ثم b على الباقي وهكذا؛ آخر باق غير منعدم هو PGCD(a ; b). بيزو: يوجد عددان صحيحان u و v بحيث au + bv = PGCD(a ; b) (نحصل عليهما بالصعود في القسمات). للمعادلة ax + by = c حلول صحيحة إذا وفقط إذا كان PGCD(a ; b) يقسم c؛ نجد حلا خاصا ثم كل الحلول بمبرهنة غوص.",
              "Euclid's algorithm: divide a by b, then b by the remainder, and so on; the last non-zero remainder is gcd(a, b). Bézout: there are integers u and v with au + bv = gcd(a, b) (found by going back up the divisions). ax + by = c has integer solutions if and only if gcd(a, b) divides c; find one particular solution, then all of them with Gauss's theorem."),
            L("Le PGCD, c'est la plus grande taille de carreau qui pave exactement un rectangle de a sur b. Euclide retire à chaque fois le plus grand carré possible, jusqu'à ce qu'il ne reste rien.",
              "القاسم المشترك الأكبر هو أكبر قياس لبلاطة مربعة تغطي تماما مستطيلا أبعاده a و b. إقليدس ينزع في كل مرة أكبر مربع ممكن حتى لا يبقى شيء.",
              "The gcd is the largest square tile that exactly covers an a-by-b rectangle. Euclid removes the largest possible square each time, until nothing is left."),
            ["gcd 84 36", "bezout 17 5", "dioph 17 5 3"],
            ["gcd 84 36", "gcd 120 84", "bezout 17 5"]),
        lesson("congruences", L("Congruences", "الموافقات", "Congruences"),
            L("a ≡ b [n] signifie que a et b ont le même reste dans la division par n. On peut additionner et multiplier des congruences. Pour trouver le reste de aⁿ modulo m, on cherche la période des puissances de a modulo m (la première puissance qui vaut 1), puis on divise l'exposant par cette période. ax ≡ b [m] se résout en multipliant par un inverse de a modulo m.",
              "a ≡ b [n] تعني أن لـ a و b نفس الباقي في القسمة على n. يمكن جمع الموافقات وضربها. لإيجاد باقي aⁿ بترديد m نبحث عن دور قوى a بترديد m (أول قوة تساوي 1) ثم نقسم الأس على هذا الدور. نحل ax ≡ b [m] بالضرب في مقلوب a بترديد m.",
              "a ≡ b [n] means a and b have the same remainder when divided by n. Congruences can be added and multiplied. To find the remainder of aⁿ modulo m, find the period of the powers of a modulo m (the first power equal to 1), then divide the exponent by that period. ax ≡ b [m] is solved by multiplying by an inverse of a modulo m."),
            L("Les congruences, c'est l'arithmétique de l'horloge : sur une horloge de 12 heures, 15 h ≡ 3 h. Les puissances de 3 modulo 7 reviennent à 1 toutes les 6 fois : 3²⁰²⁶ se ramène à 3⁴ car 2026 = 6 × 337 + 4.",
              "الموافقات هي حساب الساعة: في ساعة من 12 ساعة، 15 ≡ 3. قوى 3 بترديد 7 تعود إلى 1 كل 6 مرات: 3²⁰²⁶ ترجع إلى 3⁴ لأن 2026 = 6 × 337 + 4.",
              "Congruences are clock arithmetic: on a 12-hour clock, 15 ≡ 3. The powers of 3 modulo 7 come back to 1 every 6 times: 3²⁰²⁶ reduces to 3⁴ because 2026 = 6 × 337 + 4."),
            ["powmod 3 2026 7", "congr 3 4 7", "factor 360"],
            ["powmod 3 2026 7", "powmod 2 100 5", "congr 3 4 7"]),
    ],
    "matrices": [
        lesson("matrices", L("Matrices et systèmes", "المصفوفات والجمل", "Matrices and systems"),
            L("Une matrice carrée A est inversible si et seulement si det A ≠ 0. Pour une matrice 2 × 2 [a b ; c d] : det = ad - bc et A⁻¹ = (1/det)·[d -b ; -c a]. Un système AX = B a alors une unique solution X = A⁻¹B. Pour calculer Aⁿ, on peut chercher les valeurs propres (racines de det(A - λI) = 0) et décomposer A.",
              "المصفوفة المربعة A قابلة للقلب إذا وفقط إذا كان det A ≠ 0. بالنسبة لمصفوفة 2 × 2 [a b ; c d]: det = ad - bc و A⁻¹ = (1/det)·[d -b ; -c a]. للجملة AX = B عندئذ حل وحيد X = A⁻¹B. لحساب Aⁿ يمكن البحث عن القيم الذاتية (جذور det(A - λI) = 0) وتفكيك A.",
              "A square matrix A is invertible if and only if det A ≠ 0. For a 2 × 2 matrix [a b ; c d]: det = ad - bc and A⁻¹ = (1/det)·[d -b ; -c a]. A system AX = B then has a unique solution X = A⁻¹B. To compute Aⁿ, find the eigenvalues (roots of det(A - λI) = 0) and decompose A."),
            L("Une matrice, c'est un tableau de nombres qui transforme des vecteurs. Le déterminant dit si cette transformation « écrase » le plan (det = 0, pas d'inverse) ou non (det ≠ 0, on peut revenir en arrière).",
              "المصفوفة جدول أعداد يحول الأشعة. المحدد يقول هل هذا التحويل «يسحق» المستوي (det = 0، لا يوجد مقلوب) أم لا (det ≠ 0، يمكن الرجوع).",
              "A matrix is a table of numbers that transforms vectors. The determinant says whether the transformation flattens the plane (det = 0, no inverse) or not (det ≠ 0, you can go back)."),
            ["matrix det [1 2 ; 3 4]", "matrix inv [2 1 ; 1 1]", "system x + y = 3 ; 2x - y = 0"],
            ["matrix det [1 2 ; 3 4]", "matrix det [2 5 ; 1 3]", "system x + y = 5 ; x - y = 1"]),
    ],
    "vectors": [
        lesson("vectors", L("Barycentres, plans et produits", "المرجح والمستويات والجداءات", "Barycentres, planes and products"),
            L("Le barycentre G de (A, a), (B, b)… (avec a + b + … ≠ 0) a pour coordonnées la moyenne pondérée des points. Dans l'espace : u·v = xx' + yy' + zz' (nul si u ⊥ v) ; u ∧ v est orthogonal à u et à v. Un vecteur normal au plan (ABC) est AB ∧ AC, ce qui donne l'équation ax + by + cz + d = 0. Distance d'un point au plan : |ax₀ + by₀ + cz₀ + d|/√(a² + b² + c²).",
              "المرجح G للنقط المثقلة (A, a) و (B, b)… (مع a + b + … ≠ 0) إحداثياته هي المتوسط المرجح للنقط. في الفضاء: u·v = xx' + yy' + zz' (منعدم إذا كان u ⊥ v) ؛ u ∧ v عمودي على u و v. شعاع ناظمي للمستوي (ABC) هو AB ∧ AC، ومنه المعادلة ax + by + cz + d = 0. المسافة بين نقطة ومستو: |ax₀ + by₀ + cz₀ + d|/√(a² + b² + c²).",
              "The barycentre G of (A, a), (B, b)… (with a + b + … ≠ 0) has the weighted average of the points as coordinates. In space: u·v = xx' + yy' + zz' (zero if u ⊥ v); u ∧ v is orthogonal to both u and v. A normal vector to the plane (ABC) is AB ∧ AC, which gives ax + by + cz + d = 0. Distance from a point to the plane: |ax₀ + by₀ + cz₀ + d|/√(a² + b² + c²)."),
            L("Le barycentre, c'est le point d'équilibre : si on pose des masses a, b… sur les points, G est l'endroit où il faut tenir pour que tout soit en équilibre.",
              "المرجح هو نقطة التوازن: إذا وضعنا كتلا a و b… على النقط فإن G هي المكان الذي يجب أن نمسك منه ليتوازن الكل.",
              "The barycentre is the balance point: put masses a, b… on the points, and G is where you must hold for everything to balance."),
            ["bary A(1,2):2 ; B(3,4):-1 ; C(0,1):1", "plane A(1,0,0) B(0,1,0) C(0,0,1)", "distance (1,2,3) ; x + y + z - 1 = 0"],
            ["plane A(1,0,0) B(0,1,0) C(0,0,1)", "vectors u(1,2,3) v(4,5,6)", "distance (1,2,3) ; x + y + z - 1 = 0"]),
    ],
    "conics": [
        lesson("conics", L("Coniques", "المخروطيات", "Conics"),
            L("On ramène l'équation à une forme réduite en complétant les carrés. X²/p + Y²/q = 1 avec p, q > 0 : ellipse (cercle si p = q), de demi-axes √p et √q. X²/p - Y²/q = 1 : hyperbole, d'asymptotes Y = ±(√q/√p)X. Y² = 2kX : parabole de foyer (k/2 ; 0) et de directrice X = -k/2. L'excentricité e = c/a vaut < 1 pour l'ellipse, 1 pour la parabole, > 1 pour l'hyperbole.",
              "نحول المعادلة إلى شكل مختزل بإكمال المربعات. X²/p + Y²/q = 1 مع p, q > 0: قطع ناقص (دائرة إذا كان p = q) نصفا محوريه √p و √q. X²/p - Y²/q = 1: قطع زائد مقارباه Y = ±(√q/√p)X. Y² = 2kX: قطع مكافئ محرقه (k/2 ; 0) ودليله X = -k/2. الاختلاف المركزي e = c/a أصغر من 1 للقطع الناقص، يساوي 1 للمكافئ، وأكبر من 1 للزائد.",
              "Bring the equation to a reduced form by completing squares. X²/p + Y²/q = 1 with p, q > 0: ellipse (a circle if p = q), half-axes √p and √q. X²/p - Y²/q = 1: hyperbola, asymptotes Y = ±(√q/√p)X. Y² = 2kX: parabola with focus (k/2, 0) and directrix X = -k/2. The eccentricity e = c/a is < 1 for an ellipse, 1 for a parabola, > 1 for a hyperbola."),
            L("Regarde les signes devant x² et y² : même signe → ellipse (ou cercle) ; signes opposés → hyperbole ; un seul carré → parabole.",
              "انظر إلى الإشارتين أمام x² و y²: نفس الإشارة → قطع ناقص (أو دائرة) ؛ إشارتان مختلفتان → قطع زائد ؛ مربع واحد فقط → قطع مكافئ.",
              "Look at the signs in front of x² and y²: same sign → ellipse (or circle); opposite signs → hyperbola; only one square → parabola."),
            ["conic 9x^2 + 4y^2 - 36 = 0", "conic x^2 - 4y^2 - 4 = 0", "conic y^2 - 4x = 0"],
            ["conic 9x^2 + 4y^2 - 36 = 0", "conic x^2 + y^2 - 4x + 2y - 4 = 0", "conic y^2 - 4x = 0"]),
    ],
    "param": [
        lesson("param", L("Courbes paramétrées", "المنحنيات الوسيطية", "Parametric curves"),
            L("Une courbe paramétrée est l'ensemble des points M(t) = (x(t) ; y(t)). On étudie x et y ensemble : on calcule x'(t) et y'(t) et on dresse un tableau de variations conjoint. Le vecteur (x'(t) ; y'(t)) est la vitesse et dirige la tangente : tangente horizontale si y'(t) = 0 et x'(t) ≠ 0, verticale si x'(t) = 0 et y'(t) ≠ 0.",
              "المنحنى الوسيطي هو مجموعة النقط M(t) = (x(t) ; y(t)). ندرس x و y معا: نحسب x'(t) و y'(t) ونرسم جدول تغيرات مشتركا. الشعاع (x'(t) ; y'(t)) هو السرعة ويوجه المماس: مماس أفقي إذا كان y'(t) = 0 و x'(t) ≠ 0، وعمودي إذا كان x'(t) = 0 و y'(t) ≠ 0.",
              "A parametric curve is the set of points M(t) = (x(t), y(t)). Study x and y together: compute x'(t) and y'(t) and draw a joint variation table. The vector (x'(t), y'(t)) is the velocity and gives the tangent's direction: horizontal tangent if y'(t) = 0 and x'(t) ≠ 0, vertical if x'(t) = 0 and y'(t) ≠ 0."),
            L("Imagine une fourmi qui se déplace : t est le temps, x(t) et y(t) sont sa position. Le tableau dit quand elle va vers la droite ou la gauche (signe de x') et vers le haut ou le bas (signe de y').",
              "تخيل نملة تتحرك: t هو الزمن و x(t) و y(t) موقعها. الجدول يقول متى تتجه يمينا أو يسارا (إشارة x') ومتى تصعد أو تنزل (إشارة y').",
              "Picture an ant moving: t is time, x(t) and y(t) are its position. The table says when it moves right or left (sign of x') and up or down (sign of y')."),
            ["param t^2 - 2t ; t^3 - 3t at 0", "param cos t ; sin(2t)"],
            ["derive x^2 - 2x", "derive x^3 - 3x", "derive cos(x)"]),
    ],
    "probability": [
        lesson("counting", L("Dénombrement et loi binomiale", "العد والقانون الثنائي", "Counting and the binomial law"),
            L("Choisir k éléments parmi n sans ordre : C(n ; k) = n!/(k!(n - k)!). Avec ordre et sans répétition : A(n ; k) = n!/(n - k)!. Avec répétition : nᵏ. Si on répète n fois, de façon indépendante, une épreuve de probabilité de succès p, le nombre X de succès suit la loi binomiale B(n ; p) : P(X = k) = C(n ; k)·pᵏ·(1 - p)ⁿ⁻ᵏ, E(X) = np, V(X) = np(1 - p).",
              "اختيار k عناصر من بين n دون ترتيب: C(n ; k) = n!/(k!(n - k)!). مع الترتيب ودون تكرار: A(n ; k) = n!/(n - k)!. مع التكرار: nᵏ. إذا كررنا n مرة وبشكل مستقل تجربة احتمال نجاحها p فإن عدد النجاحات X يتبع القانون الثنائي B(n ; p): P(X = k) = C(n ; k)·pᵏ·(1 - p)ⁿ⁻ᵏ ، E(X) = np ، V(X) = np(1 - p).",
              "Choosing k items among n without order: C(n, k) = n!/(k!(n - k)!). With order, no repetition: A(n, k) = n!/(n - k)!. With repetition: nᵏ. If a trial with success probability p is repeated n times independently, the number X of successes follows the binomial law B(n, p): P(X = k) = C(n, k)·pᵏ·(1 - p)ⁿ⁻ᵏ, E(X) = np, V(X) = np(1 - p)."),
            L("C(n ; k) compte les équipes de k joueurs qu'on peut former avec n élèves (l'ordre ne compte pas). Dans la loi binomiale, C(n ; k) choisit quelles épreuves sont des succès, pᵏ est la chance que ces k soient des succès, et (1 - p)ⁿ⁻ᵏ que les autres soient des échecs.",
              "C(n ; k) يعد الفرق ذات k لاعبين التي يمكن تكوينها من n تلاميذ (الترتيب غير مهم). في القانون الثنائي، C(n ; k) يختار أي التجارب ناجحة، و pᵏ احتمال نجاح هذه k، و (1 - p)ⁿ⁻ᵏ احتمال فشل الأخرى.",
              "C(n, k) counts the teams of k players you can form from n students (order does not matter). In the binomial law, C(n, k) chooses which trials succeed, pᵏ is the chance those k succeed, and (1 - p)ⁿ⁻ᵏ that the others fail."),
            ["comb 10 3", "binom 5 1/3 2"],
            ["comb 10 3", "comb 8 2", "binom 5 1/3 2", "binom 4 1/2 2"]),
        lesson("conditional", L("Probabilités conditionnelles et échantillonnage", "الاحتمالات الشرطية والمعاينة", "Conditional probability and sampling"),
            L("Probabilités totales : P(B) = P(A)·P_A(B) + P(Ā)·P_Ā(B). Formule de Bayes : P_B(A) = P(A)·P_A(B)/P(B). Échantillonnage : si n ≥ 30, np ≥ 5 et n(1 - p) ≥ 5, l'intervalle de fluctuation au seuil 95 % de la fréquence est [p - 1,96√(p(1 - p)/n) ; p + 1,96√(p(1 - p)/n)]. Si la fréquence observée est hors de cet intervalle, on rejette l'hypothèse (risque 5 %).",
              "الاحتمالات الكلية: P(B) = P(A)·P_A(B) + P(Ā)·P_Ā(B). صيغة بايز: P_B(A) = P(A)·P_A(B)/P(B). المعاينة: إذا كان n ≥ 30 و np ≥ 5 و n(1 - p) ≥ 5 فإن مجال التذبذب عند عتبة 95% للتواتر هو [p - 1,96√(p(1 - p)/n) ; p + 1,96√(p(1 - p)/n)]. إذا كان التواتر الملاحظ خارج هذا المجال نرفض الفرضية (خطر 5%).",
              "Total probability: P(B) = P(A)·P_A(B) + P(Ā)·P_Ā(B). Bayes: P_B(A) = P(A)·P_A(B)/P(B). Sampling: if n ≥ 30, np ≥ 5 and n(1 - p) ≥ 5, the 95% fluctuation interval of the frequency is [p - 1.96√(p(1 - p)/n), p + 1.96√(p(1 - p)/n)]. If the observed frequency is outside it, reject the hypothesis (5% risk)."),
            L("Dessine un arbre : une branche par cas (A ou Ā), puis une branche par résultat (B ou non B). P(B), c'est la somme des chemins qui mènent à B. Bayes, c'est la part du chemin « A puis B » dans tout P(B).",
              "ارسم شجرة: فرع لكل حالة (A أو Ā) ثم فرع لكل نتيجة (B أو ليس B). P(B) هو مجموع المسارات المؤدية إلى B. وبايز هو حصة المسار «A ثم B» من كل P(B).",
              "Draw a tree: one branch per case (A or Ā), then one per outcome (B or not B). P(B) is the sum of the paths leading to B. Bayes is the share of the path 'A then B' in all of P(B)."),
            ["bayes 0.3 ; 0.4 ; 0.1", "fluct 0.5 100 0.6"],
            ["bayes 0.3 ; 0.4 ; 0.1", "bayes 0.5 ; 0.2 ; 0.6"]),
    ],
}


def main():
    from lessons_sciences import SCIENCES
    from lessons_literary import LITERARY
    from lessons_humanities import HUMANITIES
    LESSONS.update(SCIENCES)
    LESSONS.update(LITERARY)
    LESSONS.update(HUMANITIES)
    from lessons_french import FRENCH_CD, FRENCH_LM
    from lessons_english import ENGLISH
    LESSONS.update(FRENCH_CD)
    LESSONS.update(FRENCH_LM)
    LESSONS.update(ENGLISH)
    # Structured courses replace the one-paragraph ones with the same id; new ones come first.
    from lessons_math_rich import RICH
    from lessons_math_rich2 import RICH2
    from lessons_physics_rich import RICH_PHYS
    from lessons_physics_rich2 import RICH_PHYS2
    from lessons_math_rich3 import RICH3
    from lessons_sciences_rich import RICH_SCI
    for ch, rich in [*RICH.items(), *RICH2.items(), *RICH_PHYS.items(), *RICH_PHYS2.items(), *RICH3.items(), *RICH_SCI.items()]:
        old = LESSONS.get(ch, [])
        ids = [l["id"] for l in rich]
        LESSONS[ch] = rich + [l for l in old if l["id"] not in ids]
    # Figures (diagrams and graphs) of the science lessons, drawn by tools/figures.py.
    import figures
    figures.main()
    for ls in LESSONS.values():
        for l in ls:
            if l["id"] in figures.FIGURES:
                l["figures"] = [{"file": f, "caption": cap} for f, cap in figures.FIGURES[l["id"]]]
    unused = set(figures.FIGURES) - {l["id"] for ls in LESSONS.values() for l in ls}
    assert not unused, unused
    cmds = sorted({c for ls in LESSONS.values() for l in ls for c in l["examples"] + l["exercises"] if isinstance(c, str)})
    for ls in LESSONS.values():
        for l in ls:
            for e in l["exercises"]:
                if isinstance(e, dict):
                    n = {len(e["choices"][k]) for k in ("fr", "ar", "en")}
                    assert len(n) == 1 and 0 <= e["right"] < n.pop(), e
    res = subprocess.run([str(MATHE), "batch", "fr"], input="\n".join(cmds) + "\n", capture_output=True, text=True, check=True)
    bad = [(c, r) for c, r in zip(cmds, res.stdout.splitlines()) if not r.startswith("ok")]
    for c, r in bad:
        print(f"✗ {c}: {r}")
    if bad:
        sys.exit(1)
    out = ROOT / "app" / "assets" / "lessons.json"
    # The version lets the app tell whether a downloaded update is newer than its own copy.
    import time
    data = {"_version": int(time.strftime("%Y%m%d%H%M")), **LESSONS}
    out.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")
    n = sum(len(v) for v in LESSONS.values())
    print(f"{n} lessons in {len(LESSONS)} chapters, {len(cmds)} engine commands all verified → {out}")


if __name__ == "__main__":
    main()
