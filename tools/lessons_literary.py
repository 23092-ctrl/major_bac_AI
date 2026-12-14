"""Lessons of the literary series (7AS Lettres modernes and Lettres originales) that the
scientific series do not have: second-degree equations and inequations (first chapter of both
books), inheritance shares and Islamic measures (« تنظيم المعطيات », Lettres originales).

The inheritance lesson teaches the arithmetic only; the shares themselves come from fiqh and
are always given in the exercises, as in the IPN textbook."""


def L(fr, ar, en):
    return {"fr": fr, "ar": ar, "en": en}


def lesson(id, title, explain, simpler, examples, exercises):
    return {"id": id, "title": title, "explain": explain, "simpler": simpler, "examples": examples, "exercises": exercises}


LITERARY = {
    "equations": [
        lesson("quadratic", L("Équations et inéquations du second degré", "معادلات ومتراجحات الدرجة الثانية", "Quadratic equations and inequations"),
            L("Pour ax² + bx + c = 0 (a ≠ 0), on calcule le discriminant Δ = b² - 4ac. Si Δ > 0, deux solutions x₁ = (-b - √Δ)/(2a) et x₂ = (-b + √Δ)/(2a) ; si Δ = 0, une solution double x₀ = -b/(2a) ; si Δ < 0, pas de solution réelle. Signe du trinôme : il a le signe de a à l'extérieur des racines et le signe contraire entre elles ; si Δ < 0, il a toujours le signe de a. Pour une inéquation, on fait le tableau de signes et on lit l'ensemble des solutions.",
              "لحل ax² + bx + c = 0 (a ≠ 0) نحسب المميز Δ = b² - 4ac. إذا كان Δ > 0 فللمعادلة حلان x₁ = (-b - √Δ)/(2a) و x₂ = (-b + √Δ)/(2a)؛ إذا كان Δ = 0 فلها حل مضاعف x₀ = -b/(2a)؛ إذا كان Δ < 0 فليس لها حل حقيقي. إشارة ثلاثي الحدود: له إشارة a خارج الجذرين وعكس إشارة a بينهما؛ وإذا كان Δ < 0 فله دائما إشارة a. لحل متراجحة نضع جدول الإشارة ونقرأ مجموعة الحلول.",
              "For ax² + bx + c = 0 (a ≠ 0), compute the discriminant Δ = b² - 4ac. If Δ > 0, two solutions x₁ = (-b - √Δ)/(2a) and x₂ = (-b + √Δ)/(2a); if Δ = 0, one double solution x₀ = -b/(2a); if Δ < 0, no real solution. Sign of the trinomial: the sign of a outside the roots, the opposite sign between them; if Δ < 0, always the sign of a. For an inequation, make the sign table and read the solution set."),
            L("Δ dit combien de fois la parabole touche l'axe des x : deux fois (Δ > 0), une fois (Δ = 0) ou jamais (Δ < 0). Si a > 0 la parabole sourit : elle est négative seulement entre ses deux racines. Pour x² - 5x + 6 > 0 : racines 2 et 3, donc positive en dehors, S = ]-∞ ; 2[ ∪ ]3 ; +∞[.",
              "المميز Δ يخبرنا كم مرة يلمس المنحنى محور الفواصل: مرتين (Δ > 0) أو مرة (Δ = 0) أو لا يلمسه (Δ < 0). إذا كان a > 0 فالمنحنى مفتوح إلى الأعلى: يكون سالبا فقط بين الجذرين. بالنسبة لـ x² - 5x + 6 > 0: الجذران 2 و 3، إذن موجب خارجهما، S = ]-∞ ; 2[ ∪ ]3 ; +∞[.",
              "Δ tells how many times the parabola touches the x-axis: twice (Δ > 0), once (Δ = 0) or never (Δ < 0). If a > 0 the parabola smiles: it is negative only between its roots. For x² - 5x + 6 > 0: roots 2 and 3, so positive outside, S = (-∞, 2) ∪ (3, +∞)."),
            ["solve x^2 - 5x + 6 = 0", "solve x^2 - 5x + 6 > 0", "solve 2x + 3 <= 7"],
            ["solve x^2 - x - 6 = 0", "solve x^2 + x + 1 = 0", "solve -2x^2 + 3x + 2 >= 0", "solve x^2 - 4x + 4 = 0"]),
    ],
    "heritage": [
        lesson("heritage", L("Calcul des parts d'une succession", "حساب التركة", "Computing inheritance shares"),
            L("Les parts fixées (furûd) sont des fractions : 1/2, 1/4, 1/8, 2/3, 1/3 et 1/6 ; l'exercice dit qui reçoit quoi. Méthode : 1) le dénominateur commun des parts (asl al-mas'ala) = le PPCM des dénominateurs ; 2) chaque part en « sihâm » sur ce dénominateur ; 3) on compare la somme des sihâm au dénominateur : égale, le problème est juste (ʿâdila) ; plus grande, c'est le ʿawl : le dénominateur devient la somme et chaque part diminue ; plus petite (nâqisa), le reste va à l'héritier résiduaire (ta'sîb) s'il y en a un ; 4) montant = succession × sihâm / dénominateur, et pourcentage = sihâm / dénominateur × 100.",
              "الفروض المقدرة كسور: النصف والربع والثمن والثلثان والثلث والسدس، والتمرين يحدد فرض كل وارث. الطريقة: 1) أصل المسألة = المضاعف المشترك الأصغر للمقامات؛ 2) نكتب كل فرض سهاما من هذا الأصل؛ 3) نقارن مجموع السهام بالأصل: إن تساويا فالمسألة عادلة؛ وإن زاد المجموع فهي عائلة: تعول إلى مجموع السهام وينقص كل نصيب؛ وإن نقص فهي ناقصة: الباقي للعاصب إن وجد؛ 4) قيمة النصيب = التركة × السهام ÷ الأصل، والنسبة المئوية = السهام ÷ الأصل × 100.",
              "The fixed shares (furud) are fractions: 1/2, 1/4, 1/8, 2/3, 1/3 and 1/6; the exercise says who receives what. Method: 1) the common denominator (asl al-mas'ala) = the LCM of the denominators; 2) each share as 'siham' out of it; 3) compare the sum of the siham with the denominator: equal, the problem is exact (ʿadila); larger, it is ʿawl: the denominator becomes the sum and every share shrinks; smaller (naqisa), the rest goes to the residuary heir (ta'sib) if there is one; 4) amount = estate × siham / denominator, percentage = siham / denominator × 100."),
            L("Imagine un gâteau coupé en 6 parts égales. Le mari a droit à 1/2 (3 parts), les deux sœurs à 2/3 (4 parts) : il faudrait 7 parts ! On coupe alors le gâteau en 7 : chacun garde son nombre de parts, mais les parts sont plus petites. C'est le ʿawl : le mari reçoit 3/7 au lieu de 1/2.",
              "تخيل كعكة مقسمة إلى 6 أجزاء متساوية. للزوج النصف (3 أجزاء) وللشقيقتين الثلثان (4 أجزاء): نحتاج إلى 7 أجزاء! فنقسم الكعكة إلى 7: يحتفظ كل واحد بعدد أجزائه لكن الأجزاء أصغر. هذا هو العول: يأخذ الزوج 3/7 بدلا من النصف.",
              "Picture a cake cut into 6 equal pieces. The husband gets 1/2 (3 pieces), the two sisters 2/3 (4 pieces): that needs 7 pieces! So cut the cake into 7: everyone keeps their number of pieces, but the pieces are smaller. That is ʿawl: the husband gets 3/7 instead of 1/2."),
            ["heritage 460000 ; الزوج 1/2 ; الأم 1/6 ; الشقيقتان 2/3 ; الإخوة لأم 1/3", "heritage 240000 ; الزوجة 1/8 ; البنتان 2/3 ; الأب 1/6 ; الأب (تعصيبا) rest"],
            ["heritage 120000 ; الزوج 1/2 ; الشقيقتان 2/3", "heritage 600000 ; الأم 1/6 ; البنتان 2/3 ; الأخ الشقيق rest", "heritage 72000 ; البنت 1/2 ; بنت الابن 1/6 ; الأخت الشقيقة rest"]),
    ],
    "measures": [
        lesson("measures", L("Mesures islamiques", "المقاييس الإسلامية", "Islamic measures"),
            L("Capacité (de grain) : 1 sâ' = 4 mudd ≈ 2,5 kg ; 1 wasq = 60 sâ' ≈ 150 kg. Poids : 1 dirham ≈ 2,975 g = 6 dâniq ; 10 dirhams = 7 mithqâl (1 mithqâl = 1 dinar ≈ 4,25 g) ; 1 ûqiyya = 40 dirhams ; 1 ratl = 144 dirhams. Longueur : 1 dhirâ' ≈ 46 cm ; 1 mîl ≈ 1609 m ; 1 farsakh = 3 mîl ; 1 barîd = 4 farsakh. Entre deux unités islamiques, on utilise le rapport exact ; vers les unités modernes, la valeur approchée des tables (elle varie selon les écoles juridiques).",
              "الكيل (للحبوب): 1 صاع = 4 أمداد ≈ 2,5 kg ؛ 1 وسق = 60 صاعا ≈ 150 kg. الوزن: 1 درهم ≈ 2,975 g = 6 دوانق ؛ 10 دراهم = 7 مثاقيل (1 مثقال = 1 دينار ≈ 4,25 g) ؛ 1 أوقية = 40 درهما ؛ 1 رطل = 144 درهما. الطول: 1 ذراع ≈ 46 cm ؛ 1 ميل ≈ 1609 m ؛ 1 فرسخ = 3 أميال ؛ 1 بريد = 4 فراسخ. بين وحدتين إسلاميتين نستعمل النسبة المضبوطة؛ وإلى الوحدات الحديثة القيمة التقريبية من الجداول (وتختلف حسب المذاهب الفقهية).",
              "Capacity (of grain): 1 sa' = 4 mudd ≈ 2.5 kg; 1 wasq = 60 sa' ≈ 150 kg. Weight: 1 dirham ≈ 2.975 g = 6 daniq; 10 dirhams = 7 mithqal (1 mithqal = 1 dinar ≈ 4.25 g); 1 uqiyya = 40 dirhams; 1 ratl = 144 dirhams. Length: 1 dhira' ≈ 46 cm; 1 mil ≈ 1609 m; 1 farsakh = 3 mil; 1 barid = 4 farsakh. Between two Islamic units use the exact ratio; to modern units, the approximate value of the tables (it varies with the schools of law)."),
            L("C'est comme les euros et les centimes : on multiplie par le rapport. 3 wasq = 3 × 60 = 180 sâ'. Pour aller vers les kg : 3 wasq ≈ 3 × 150 = 450 kg. Pour le mithqâl : 10 dirhams pèsent comme 7 mithqâl, donc 7 mithqâl = 10 dirhams.",
              "مثل الأوقية والخمس: نضرب في النسبة. 3 أوسق = 3 × 60 = 180 صاعا. وللتحويل إلى الكيلوغرام: 3 أوسق ≈ 3 × 150 = 450 kg. وبالنسبة للمثقال: 10 دراهم تزن 7 مثاقيل، إذن 7 مثاقيل = 10 دراهم.",
              "It is like dollars and cents: multiply by the ratio. 3 wasq = 3 × 60 = 180 sa'. To kg: 3 wasq ≈ 3 × 150 = 450 kg. For the mithqal: 10 dirhams weigh as much as 7 mithqal, so 7 mithqal = 10 dirhams."),
            ["measure 3 وسق صاع", "measure 7 مثقال درهم", "measure 5 وسق kg"],
            ["measure 2 صاع مد", "measure 14 مثقال درهم", "measure 3 فرسخ ميل", "measure 48 ميل km"]),
    ],
}
