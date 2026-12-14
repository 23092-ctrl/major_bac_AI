// "Explain me limits" / "c'est quoi une primitive" / "اشرح لي المشتقة": find the lesson
// the student is asking about, so the tutor teaches instead of solving.

const _explainWords = [
  'explique', 'expliquer', 'explication', "c'est quoi", 'cest quoi', "qu'est-ce", 'quest-ce', "qu'est ce", 'quest ce', 'c quoi', 'quand ', 'qui est', 'qui était', 'cours sur', 'cours de', 'leçon sur', 'lecon sur', 'comprends pas', 'comprend pas', 'apprendre',
  'explain', 'what is', 'what are', 'what was', 'when ', 'who was', 'who is', 'teach me', 'lesson on', "don't understand", 'dont understand', 'learn',
  'اشرح', 'شرح', 'ما هو', 'ما هي', 'ما معنى', 'متى', 'من هو', 'من هي', 'عرف', 'عرّف', 'درس', 'لم أفهم', 'لا أفهم', 'علمني', 'أريد أن أفهم',
];

/// (chapter id, lesson id) per keyword; the first match wins, so specific words come first.
const _topics = <(String, String, List<String>)>[
  // Subjects taught in Arabic (history-geography, Islamic education, philosophy, Arabic),
  // then physics-chemistry and natural sciences first: their words are more specific.
  // French and English (C/D): their keywords are specific, so they come first.
  ('fr_resume', 'resume', ['résumé de texte', 'resume de texte', 'faire un résumé', 'faire un resume', 'résumer un texte', 'summarise a text', 'summarise a french', 'summarize a french', 'تلخيص النص', 'ألخص نصا', 'تلخيص نص']),
  ('fr_discussion', 'discussion', ['rédiger une discussion', 'rediger une discussion', 'une discussion', 'french discussion', 'المناقشة بالفرنسية']),
  ('fr_connecteurs', 'connecteurs', ['connecteur', 'connectives', 'mots de liaison', 'أدوات الربط']),
  ('fr_ntic', 'ntic', ['fracture numérique', 'fracture numerique', 'digital divide', 'ntic', 'الفجوة الرقمية']),
  ('fr_science', 'science', ['double aspect de la science', 'double face of science', 'joliot', 'الوجه المزدوج للعلم']),
  ('fr_culture', 'culture', ['siegfried', 'jacquard', 'culture selon', 'الثقافة حسب']),
  ('fr_litterature', 'litterature', ['littérature engagée', 'litterature engagee', 'committed literature', 'sartre', 'robbe-grillet', 'الأدب الملتزم']),
  ('fr_relations', 'relations', ['mondialisation', 'globalisation', 'globalization', 'sud-sud', 'south-south', 'العولمة']),
  ('fr_tensions', 'tensions', ['racisme', 'racism', 'délinquance', 'delinquance', 'delinquency', 'العنصرية', 'الجنوح']),
  ('fr_citoyennete', 'citoyennete', ['citoyenneté', 'citoyennete', 'citizenship', 'gouvernance', 'governance', 'malouma', 'المواطنة', 'المعلومة']),
  ('fr_documents', 'documents', ['lettre de motivation', 'cover letter', 'curriculum vitae', 'procès-verbal', 'proces-verbal', 'رسالة التحفيز', 'السيرة الذاتية']),
  ('en_causative', 'causative', ['causative', 'causatif', 'التسبيب']),
  ('en_linking', 'linking', ['fanboys', 'coordinating conjunction', 'أدوات العطف']),
  ('en_opinion', 'opinion', ['opinion in english', 'son avis en anglais', 'رأيي بالإنجليزية', 'agree and disagree']),
  ('en_process', 'process', ['passive voice', 'voix passive', 'المبني للمجهول']),
  ('en_reported', 'reported', ['reported speech', 'discours rapporté', 'discours rapporte', 'الكلام المنقول']),
  ('en_tags', 'tags', ['question tag', 'أسئلة التأكيد']),
  ('en_wishes', 'wishes', ['hope and wish', 'hope et wish', 'hope و wish']),
  ('en_preferences', 'preferences', ['would rather']),
  ('en_modals', 'modals', ['modal verb', 'verbes modaux', 'الأفعال الناقصة']),
  ('hg_terms', 'terms', ['rideau de fer', 'iron curtain', 'non-align', 'tiers-monde', 'third world', 'nkrumah', 'ligue musulmane', 'balance commerciale', 'trade balance', 'surpâturage', 'overgrazing', 'repos biologique', 'inflation', 'الستار الحديدي', 'عدم الانحياز', 'العالم الثالث', 'نكروما', 'الرابطة الإسلامية', 'الميزان التجاري', 'الرعي الجائر', 'الراحة البيولوجية', 'التضخم']),
  ('hist_world', 'un_coldwar', ['guerre froide', 'cold war', 'nations unies', 'onu', 'united nations', 'ordre mondial', 'world order', 'الحرب الباردة', 'الأمم المتحدة', 'النظام العالمي']),
  ('hist_liberation', 'liberation', ['indépendance', 'independance', 'independence', 'libération', 'liberation', 'colonisation', 'décolonisation', 'استقلال', 'الاستقلال', 'استقلت', 'استقل ', 'حركات التحرر', 'الاستعمار', 'المقاومة']),
  ('hist_orgs', 'orgs', ['ligue arabe', 'arab league', 'union africaine', 'african union', 'oua', 'جامعة الدول العربية', 'الاتحاد الإفريقي', 'منظمة الوحدة الإفريقية']),
  ('hist_civ', 'civilisation', ['civilisation', 'civilization', 'الحضارة']),
  ('geo_people', 'mauritania_people', ['urbanisation', 'urbanization', 'population de la mauritanie', 'التحضر', 'السكان في موريتانيا', 'سكان موريتانيا']),
  ('geo_economy', 'mauritania_economy', ['pêche', 'peche', 'fishing', 'snim', 'agriculture', 'élevage', 'économie mauritanienne', 'الصيد البحري', 'اسنيم', 'الزراعة', 'الاقتصاد الموريتاني']),
  ('geo_nature', 'mauritania_nature', ['climat', 'climate', 'relief', 'désertification', 'desertification', 'مناخ', 'تضاريس', 'تصحر']),
  ('geo_world', 'world', ['monde arabe', 'arab world', 'économie chinoise', 'economie chinoise', 'chinese economy', 'china', 'chine', 'économie américaine', 'الوطن العربي', 'الاقتصاد الصيني', 'الاقتصاد الأمريكي', 'القوى العظمى']),
  ('quran_ahqaf', 'ahqaf', ['ahqaf', 'ahqâf', 'الأحقاف']),
  ('quran_muhammad', 'muhammad', ['sourate muhammad', 'surat muhammad', 'سورة محمد', 'سورة القتال']),
  ('islam_inheritance', 'faraid', ["'awl", 'fara', 'succession', 'héritage', 'inheritance', 'العول', 'الفرائض', 'المواريث', 'الميراث', 'العصبة']),
  ('islam_usul', 'madhahib_fatwa', ['fatwa', 'école juridique', 'écoles juridiques', 'quatre écoles', 'madhhab', 'schools of law', 'four schools', 'الفتوى', 'المذاهب', 'المذهب']),
  ('islam_governance', 'governance_justice', ['choura', 'shura', 'imamat', 'qada', 'الشورى', 'الإمامة', 'القضاء', 'الشهادة']),
  ('phil_method', 'bac_text', ['épreuve de philosophie', 'méthode de philosophie', 'dissertation', 'philosophy exam', 'منهجية امتحان الفلسفة', 'المقال الفلسفي', 'الإشكال المحوري', 'الأطروحة']),
  ('phil_lo', 'lo_units', ['kalam', 'rationalité', 'rationality', 'العقلانية', 'علم الكلام', 'التأويل', 'التصوف']),
  ('phil_lm', 'lm_units', ['droit et la force', 'right and force', 'autrui', 'sciences humaines', 'human sciences', 'الحق والقوة', 'الغيرية', 'العلوم الإنسانية']),
  ('ar_rhetoric', 'nida', ['vocatif', 'vocative', 'النداء', 'المنادى']),
  ('ar_rhetoric', 'meters', ['mètre', 'metre', 'meter', 'taf\'îla', 'البحور', 'بحور الشعر', 'التفعيلة', 'العروض']),
  ('ar_literature', 'nahda', ['nahda', 'école littéraire', 'écoles littéraires', 'vers libre', 'free verse', 'النهضة', 'المدارس الأدبية', 'الشعر الحر', 'الرومانسية', 'المهجر']),
  ('ar_grammar', 'jumal', ['phrase qualificative', "phrase d'état", 'fonction grammaticale', 'adjectival sentence', 'circumstantial sentence', 'الجملة النعتية', 'الجملة الحالية', 'محل من الإعراب', 'صلة الموصول']),
  ('ar_lexis', 'lexis', ['synonymie', 'antonymie', 'synonymy', 'antonymy', 'الترادف', 'التضاد', 'الاشتقاق اللغوي']),
  ('ar_rhetoric', 'image', ['métaphore', 'metaphor', 'comparaison', 'image poétique', 'الاستعارة', 'التشبيه', 'الكناية', 'الصورة الشعرية']),
  ('photoelectric', 'photoelectric', ['photoélectrique', 'photoelectrique', 'photoelectric', 'كهرضوئية']),
  ('oscillators', 'oscillators', ['pendule', 'ressort', 'oscillat', 'pendulum', 'spring', 'نواس', 'نابض']),
  ('applications', 'projectile', ['projectile', 'satellite', 'قذيفة', 'قمر اصطناعي', 'الأقمار']),
  ('magnetic', 'lorentz', ['lorentz', 'champ magnétique', 'magnetic field', 'particule chargée', 'لورنتز', 'حقل مغناطيسي']),
  ('induction', 'induction', ['induction', 'faraday', 'lenz', 'تحريض']),
  ('electricity', 'rc_rl', ['condensateur', 'bobine', 'dipôle', 'dipole', 'capacitor', 'coil', 'مكثف', 'وشيعة', 'ثنائي القطب']),
  ('interference', 'young', ['interférence', 'interference', 'young', 'frange', 'تداخل']),
  ('waves', 'waves', [' onde', 'ondes', 'wave', 'موجة', 'الموجات']),
  ('nuclear', 'nuclear', ['radioactiv', 'nucléaire', 'nucleaire', 'nuclear', 'demi-vie', 'half-life', 'fission', 'fusion', 'إشعاع', 'نووي', 'عمر النصف']),
  ('atom', 'levels', ["niveau d'énergie", "niveaux d'énergie", 'energy level', 'photon', 'atome', 'مستويات الطاقة', 'فوتون', 'ذرة']),
  ('dynamics', 'newton', ['newton', 'dynamique', 'mouvement', 'dynamics', 'نيوتن', 'تحريك', 'الحركة']),
  ('organic', 'organic', ['alcool', 'ester', 'amide', 'saponification', 'alcohol', 'كحول', 'إستر', 'أسترة', 'الأسترة', 'تصبن', 'أميد']),
  ('acids', 'acids', [' ph', 'acide', 'dosage', 'titrage', 'titration', 'acid', 'حمض', 'معايرة', 'الأحماض']),
  ('chemistry', 'quantities', ['quantité de matière', 'concentration', 'amount of substance', 'كمية المادة', 'التركيز']),
  ('reproduction', 'reproduction', ['reproduction', 'cycle sexuel', 'ovaire', 'testicule', 'fécondation', 'ovulation', 'تكاثر', 'الدورة الجنسية', 'المبيض', 'الخصية', 'الإخصاب']),
  ('genetics', 'monohybrid', ['génétique', 'genetique', 'genetics', 'croisement', 'allèle', 'hybrid', 'وراثة', 'الوراثة', 'تزاوج', 'حليل']),
  ('nerve', 'nerve', ['nerf', 'nerveu', 'neurone', 'synapse', "potentiel d'action", 'action potential', 'nerve', 'عصب', 'عصبون', 'مشبك', 'كمون العمل']),
  ('geology', 'geology', ['géologie', 'geologie', 'geology', 'minier', 'minière', 'zouérat', 'جيولوجيا', 'الثروات المعدنية']),
  ('functions', 'limits', ['limite', 'limit', 'نهاية', 'النهايات', 'forme indéterminée', 'عدم التعيين']),
  ('functions', 'derivatives', ['dérivée', 'derivee', 'dériver', 'derivative', 'tangente', 'tangent', 'مشتقة', 'الاشتقاق', 'المماس']),
  ('study', 'study', ['étude de fonction', 'etude de fonction', 'variations', 'function study', 'دراسة الدالة', 'دراسة دالة', 'جدول التغيرات']),
  ('lnexp', 'lnexp', ['logarithme', 'exponentielle', 'logarithm', 'exponential', ' ln', 'اللوغاريتم', 'الأسية', 'لوغاريتم']),
  ('sequences', 'sequences', ['suite', 'sequence', 'arithmétique et géométrique', 'متتالية', 'المتتاليات']),
  ('integrals', 'primitives', ['primitive', 'antiderivative', 'دالة أصلية', 'الدوال الأصلية']),
  ('integrals', 'integrals', ['intégrale', 'integrale', 'integral', 'aire', 'area', 'تكامل', 'التكامل', 'مساحة']),
  ('ode', 'ode', ['différentielle', 'differentielle', 'differential', 'تفاضلية']),
  ('complex', 'cequations', ['équation dans c', 'equation dans c', 'dans ℂ', 'in ℂ', 'المعادلات في ℂ']),
  ('complex', 'forms', ['complexe', 'complex', 'module', 'argument', 'مركب', 'المركبة', 'الطويلة', 'العمدة']),
  ('transformations', 'transformations', ['transformation', 'similitude', 'rotation', 'homothétie', 'similarity', 'تحويل', 'التحويلات', 'دوران', 'تشابه', 'تحاك']),
  ('arithmetic', 'congruences', ['congruence', 'modulo', 'الموافقة', 'الموافقات']),
  ('arithmetic', 'gcd', ['pgcd', 'bézout', 'bezout', 'gcd', 'diophant', 'arithmétique', 'arithmetic', 'القاسم المشترك', 'بيزو', 'الحسابيات']),
  ('matrices', 'matrices', ['matrice', 'matrix', 'déterminant', 'determinant', 'système', 'مصفوفة', 'المصفوفات', 'محدد']),
  ('vectors', 'vectors', ['barycentre', 'vecteur', 'produit scalaire', 'plan', 'vector', 'مرجح', 'شعاع', 'الجداء السلمي', 'المستوي']),
  ('conics', 'conics', ['conique', 'ellipse', 'parabole', 'hyperbole', 'conic', 'parabola', 'hyperbola', 'مخروطي', 'المخروطيات', 'قطع ناقص', 'قطع زائد', 'قطع مكافئ']),
  ('param', 'param', ['paramétrée', 'parametree', 'parametric', 'وسيطي', 'الوسيطية']),
  ('probability', 'conditional', ['conditionnelle', 'bayes', 'conditional', 'fluctuation', 'échantillonnage', 'شرطية', 'بايز', 'المعاينة']),
  ('probability', 'counting', ['probabilité', 'probability', 'binomiale', 'binomial', 'combinaison', 'dénombrement', 'احتمال', 'الاحتمالات', 'ثنائي', 'التوفيقات']),
];

/// The lesson a question asks to be taught, or null if it asks to solve something.
/// With [force], any question naming a topic (to explain the topic of an exercise).
(String, String)? lessonAsked(String question, {bool force = false}) {
  final q = question.toLowerCase();
  if (!force && !_explainWords.any(q.contains)) return null;
  // A formula in the question: solve that exercise (with its steps) rather than teach.
  if (!force && RegExp(r'(\d|\bx|\bz)\s*[\^²³+\-*/=]|[\^²√∫=]|\bx\s*\)|\(\s*x').hasMatch(q)) return null;
  for (final (ch, lesson, words) in _topics) {
    if (words.any(q.contains)) return (ch, lesson);
  }
  return null;
}
