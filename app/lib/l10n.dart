// Interface text in Arabic, French and English. The engine writes the math in the same
// language (its own templates).

import 'package:flutter/widgets.dart';

final appLang = ValueNotifier<String>('fr');

bool get isRtl => rtlLang(appLang.value);

const _t = <String, Map<String, String>>{
  'app': {'fr': 'MajorBacAI', 'ar': 'MajorBacAI', 'en': 'MajorBacAI'},
  'tagline': {
    'fr': 'Ton tuteur de maths pour le bac, sans internet.',
    'ar': 'مدرسك في الرياضيات للباكالوريا، دون إنترنت.',
    'en': 'Your bac math tutor, with no internet.',
  },
  'tab.tutor': {'fr': 'Tuteur', 'ar': 'المدرس', 'en': 'Tutor'},
  'tab.roadmap': {'fr': 'Programme', 'ar': 'البرنامج', 'en': 'Syllabus'},
  'tab.quiz': {'fr': 'Quiz', 'ar': 'اختبار', 'en': 'Quiz'},
  'tab.plan': {'fr': 'Mon plan', 'ar': 'خطتي', 'en': 'My plan'},
  'ask.hint': {'fr': 'Pose ta question… ex. dérivée de x² ln x', 'ar': 'اطرح سؤالك… مثلا مشتقة x² ln x', 'en': 'Ask… e.g. derivative of x² ln x'},
  'ask.welcome': {
    'fr': 'Salut ! Écris un exercice comme dans ton cahier : je le résous étape par étape, et chaque résultat est vérifié.',
    'ar': 'مرحبا! اكتب تمرينا كما في كراستك: أحله خطوة بخطوة، وكل نتيجة يتم التحقق منها.',
    'en': 'Hi! Type an exercise as in your notebook: I solve it step by step, and every result is checked.',
  },
  'ask.examples': {'fr': 'Exemples', 'ar': 'أمثلة', 'en': 'Examples'},
  'verified': {'fr': 'vérifié', 'ar': 'تم التحقق', 'en': 'verified'},
  'unverified': {'fr': 'non vérifié', 'ar': 'غير متحقق', 'en': 'not verified'},
  'answer': {'fr': 'Réponse', 'ar': 'الجواب', 'en': 'Answer'},
  'steps': {'fr': 'Étapes', 'ar': 'الخطوات', 'en': 'Steps'},
  'understood': {'fr': 'J\'ai compris :', 'ar': 'فهمت:', 'en': 'I understood:'},
  'not_understood': {
    'fr': 'Je n\'ai pas su résoudre ça. Essaie de reformuler, ou choisis un exemple du programme.',
    'ar': 'لم أتمكن من حل هذا. حاول إعادة الصياغة، أو اختر مثالا من البرنامج.',
    'en': 'I could not solve that. Try rephrasing, or pick an example from the syllabus.',
  },
  'offline': {'fr': 'Hors ligne', 'ar': 'دون إنترنت', 'en': 'Offline'},
  'series': {'fr': 'Série', 'ar': 'الشعبة', 'en': 'Series'},
  'series.C': {'fr': 'Mathématiques (C)', 'ar': 'الرياضيات (C)', 'en': 'Mathematics (C)'},
  'series.D': {'fr': 'Sciences naturelles (D)', 'ar': 'العلوم الطبيعية (D)', 'en': 'Natural sciences (D)'},
  'series.LM': {'fr': 'Lettres modernes (LM)', 'ar': 'الآداب العصرية (LM)', 'en': 'Modern letters (LM)'},
  'series.LO': {'fr': 'Lettres originales (LO)', 'ar': 'الآداب الأصلية (LO)', 'en': 'Original letters (LO)'},
  'fu.why': {'fr': 'Pourquoi ?', 'ar': 'لماذا؟', 'en': 'Why?'},
  'fu.another': {'fr': 'Un autre exemple', 'ar': 'مثال آخر', 'en': 'Another example'},
  'fu.exercise': {'fr': 'Un exercice', 'ar': 'تمرين', 'en': 'An exercise'},
  'fu.check': {'fr': 'Vérifier ma réponse', 'ar': 'تحقق من جوابي', 'en': 'Check my answer'},
  'fu.check_prefix': {'fr': "J'ai trouvé : ", 'ar': 'وجدت: ', 'en': 'I got: '},
  'fu.hello': {
    'fr': "Bonjour ! Je suis MajorBacAI, ton tuteur du bac. Donne-moi un exercice de maths, de physique-chimie ou de génétique, demande « explique-moi … », ou prends une photo de ton sujet.",
    'ar': 'مرحبا! أنا MajorBacAI، مدرسك للباكالوريا. أعطني تمرينا في الرياضيات أو الفيزياء والكيمياء أو الوراثة، أو قل «اشرح لي …»، أو صور موضوعك.',
    'en': "Hello! I'm MajorBacAI, your bac tutor. Give me a maths, physics-chemistry or genetics exercise, ask \"explain …\", or take a photo of your paper.",
  },
  'fu.thanks': {'fr': 'Avec plaisir ! Continue comme ça. Tu veux un exercice pour t\'entraîner ?', 'ar': 'بكل سرور! واصل هكذا. هل تريد تمرينا للتدرب؟', 'en': 'You\'re welcome! Keep going. Want an exercise to practise?'},
  'fu.why_none': {'fr': 'Je n\'ai pas de leçon sur ce point précis. Regarde les étapes de la solution : chaque ligne dit la règle utilisée.', 'ar': 'ليس لدي درس حول هذه النقطة بالذات. انظر إلى خطوات الحل: كل سطر يذكر القاعدة المستعملة.', 'en': 'I have no lesson on this exact point. Look at the solution steps: each line names the rule used.'},
  'chk.right': {'fr': '✓ Bravo, ta réponse est juste !', 'ar': '✓ أحسنت، جوابك صحيح!', 'en': '✓ Well done, your answer is right!'},
  'chk.wrong': {'fr': '✗ Pas tout à fait. Compare avec la solution ci-dessus, étape par étape.', 'ar': '✗ ليس تماما. قارن مع الحل أعلاه خطوة بخطوة.', 'en': '✗ Not quite. Compare with the solution above, step by step.'},
  'chk.how': {'fr': 'Écris ton résultat après « J\'ai trouvé : », par exemple « J\'ai trouvé : 0,63 s » ou « J\'ai trouvé : 2x ln x + x ».', 'ar': 'اكتب نتيجتك بعد «وجدت:» مثلا «وجدت: 0,63 s» أو «وجدت: 2x ln x + x».', 'en': 'Write your result after "I got:", for example "I got: 0.63 s" or "I got: 2x ln x + x".'},
  'chk.units': {'fr': 'Indice : vérifie les unités (g → kg, mL → L, km/h → m/s…).', 'ar': 'تلميح: تحقق من الوحدات: من g إلى kg، من mL إلى L، من km/h إلى m/s.', 'en': 'Hint: check the units (g → kg, mL → L, km/h → m/s…).'},
  'chk.half': {'fr': 'Indice : tu es à un facteur 2 près : as-tu oublié un ½ ou un 2 ?', 'ar': 'تلميح: الفرق عامل 2: هل نسيت ½ أو 2؟', 'en': 'Hint: you are off by a factor of 2: did you forget a ½ or a 2?'},
  'chk.pow10': {'fr': 'Indice : erreur de puissance de 10, revois les conversions et la virgule.', 'ar': 'تلميح: خطأ في قوة العشرة، راجع التحويلات والفاصلة.', 'en': 'Hint: a power-of-ten slip, check the conversions and the decimal point.'},
  'chk.sign': {'fr': 'Indice : la valeur est bonne mais le signe est faux.', 'ar': 'تلميح: القيمة صحيحة لكن الإشارة خاطئة.', 'en': 'Hint: the value is right but the sign is wrong.'},
  'lesson.mine': {'fr': 'Explication en français', 'ar': 'الشرح بالعربية', 'en': 'Explain in English'},
  'exam.title': {'fr': 'Bac blanc', 'ar': 'باكالوريا تجريبية', 'en': 'Mock bac'},
  'exam.what': {'fr': 'Jusqu\'à 10 questions, 45 minutes, noté sur 20. Correction et chapitres à revoir à la fin.', 'ar': 'حتى 10 أسئلة، 45 دقيقة، التنقيط على 20. التصحيح والفصول التي يجب مراجعتها في النهاية.', 'en': 'Up to 10 questions, 45 minutes, marked out of 20. Corrections and chapters to review at the end.'},
  'exam.preparing': {'fr': 'Préparation du sujet…', 'ar': 'تحضير الموضوع…', 'en': 'Preparing the paper…'},
  'exam.question': {'fr': 'Question', 'ar': 'السؤال', 'en': 'Question'},
  'exam.prev': {'fr': 'Précédente', 'ar': 'السابق', 'en': 'Previous'},
  'exam.next': {'fr': 'Suivante', 'ar': 'التالي', 'en': 'Next'},
  'exam.submit': {'fr': 'Rendre la copie', 'ar': 'تسليم الورقة', 'en': 'Hand in'},
  'exam.missing': {'fr': 'Questions sans réponse :', 'ar': 'أسئلة بدون جواب:', 'en': 'Unanswered questions:'},
  'exam.back': {'fr': 'Continuer', 'ar': 'متابعة', 'en': 'Keep going'},
  'exam.great': {'fr': 'Excellent ! Tu es prêt pour le bac.', 'ar': 'ممتاز! أنت مستعد للباكالوريا.', 'en': 'Excellent! You are ready for the bac.'},
  'exam.pass': {'fr': 'Admis, mais il reste des points à gagner.', 'ar': 'ناجح، لكن ما زالت هناك نقاط يمكن كسبها.', 'en': 'A pass, but there are points left to win.'},
  'exam.work': {'fr': 'Pas encore : revois les chapitres ci-dessous, puis recommence.', 'ar': 'ليس بعد: راجع الفصول أدناه ثم أعد المحاولة.', 'en': 'Not yet: review the chapters below, then try again.'},
  'exam.to_work': {'fr': 'Chapitres à revoir', 'ar': 'فصول يجب مراجعتها', 'en': 'Chapters to review'},
  'exam.corrections': {'fr': 'Correction', 'ar': 'التصحيح', 'en': 'Corrections'},
  'exam.close': {'fr': 'Terminer', 'ar': 'إنهاء', 'en': 'Done'},
  'upd.title': {'fr': 'Mettre à jour les leçons', 'ar': 'تحديث الدروس', 'en': 'Update the lessons'},
  'upd.what': {'fr': 'Optionnel, avec internet. Tout le reste marche sans connexion.', 'ar': 'اختياري، بالإنترنت. كل الباقي يعمل دون اتصال.', 'en': 'Optional, needs internet. Everything else works offline.'},
  'upd.updated': {'fr': 'Leçons mises à jour ✓', 'ar': 'تم تحديث الدروس ✓', 'en': 'Lessons updated ✓'},
  'upd.upToDate': {'fr': 'Tes leçons sont déjà à jour.', 'ar': 'دروسك محدثة بالفعل.', 'en': 'Your lessons are already up to date.'},
  'upd.offline': {'fr': 'Pas de connexion : réessaie plus tard. L\'app marche sans internet.', 'ar': 'لا يوجد اتصال: أعد المحاولة لاحقا. التطبيق يعمل دون إنترنت.', 'en': 'No connection: try later. The app works offline.'},
  'upd.none': {'fr': 'Aucune mise à jour publiée pour l\'instant.', 'ar': 'لا يوجد تحديث منشور حاليا.', 'en': 'No update published yet.'},
  'upd.invalid': {'fr': 'La mise à jour reçue est invalide ; tes leçons sont gardées.', 'ar': 'التحديث المستلم غير صالح؛ تم الاحتفاظ بدروسك.', 'en': 'The update received is invalid; your lessons are kept.'},
  'mey.title': {'fr': 'Traduire en hassaniya', 'ar': 'ساعد في الترجمة إلى الحسانية', 'en': 'Translate into Hassaniya'},
  'mey.tile': {'fr': 'Aide à traduire l\'app en hassaniya', 'ar': 'ساعد في ترجمة التطبيق إلى الحسانية', 'en': 'Help translate the app into Hassaniya'},
  'mey.tile_sub': {'fr': 'Aucune IA ne connaît le hassaniya : il vient de ceux qui le parlent.', 'ar': 'لا يعرف أي ذكاء اصطناعي الحسانية: تأتي ممن يتكلمونها.', 'en': 'No AI knows Hassaniya: it has to come from the people who speak it.'},
  'mey.why': {
    'fr': 'Le hassaniya s\'écrit peu et aucune IA ne le connaît. Écris chaque phrase comme tu la dirais à un ami, en lettres arabes. Quelques phrases suffisent : avec celles des autres élèves et professeurs, l\'app parlera hassaniya.',
    'ar': 'الحسانية قليلة الكتابة ولا يعرفها أي ذكاء اصطناعي. اكتب كل جملة كما تقولها لصديق، بالحروف العربية. بضع جمل تكفي: مع جمل التلاميذ والأساتذة الآخرين سيتكلم التطبيق الحسانية.',
    'en': 'Hassaniya is rarely written and no AI knows it. Write each sentence as you would say it to a friend, in Arabic letters. A few sentences are enough: with those of other students and teachers, the app will speak Hassaniya.',
  },
  'mey.count': {'fr': 'phrases traduites', 'ar': 'جملة مترجمة', 'en': 'sentences translated'},
  'mey.yours': {'fr': 'En hassaniya', 'ar': 'بالحسانية', 'en': 'In Hassaniya'},
  'mey.marks': {'fr': 'Garde {0}, {1}… tels quels : ce sont les formules.', 'ar': 'احتفظ بـ {0} و {1}… كما هي: إنها الصيغ.', 'en': 'Keep {0}, {1}… as they are: they are the formulas.'},
  'mey.skip': {'fr': 'Passer', 'ar': 'تخطّ', 'en': 'Skip'},
  'mey.save': {'fr': 'Enregistrer', 'ar': 'حفظ', 'en': 'Save'},
  'mey.send': {'fr': 'Envoyer mes phrases', 'ar': 'أرسل جملي', 'en': 'Send my sentences'},
  'mey.share_text': {'fr': 'Mes phrases en hassaniya pour MajorBacAI', 'ar': 'جملي بالحسانية لتطبيق MajorBacAI', 'en': 'My Hassaniya sentences for MajorBacAI'},
  'mey.privacy': {'fr': 'Tes phrases restent sur ton téléphone jusqu\'à ce que tu choisisses de les envoyer. Rien d\'autre n\'est envoyé.', 'ar': 'تبقى جملك على هاتفك حتى تختار إرسالها. لا يرسل أي شيء آخر.', 'en': 'Your sentences stay on your phone until you choose to send them. Nothing else is sent.'},
  'mey.all_done': {'fr': 'Toutes les phrases sont traduites. Merci !', 'ar': 'تمت ترجمة كل الجمل. شكرا!', 'en': 'Every sentence is translated. Thank you!'},
  'subject.math': {'fr': 'Maths', 'ar': 'الرياضيات', 'en': 'Maths'},
  'subject.pc': {'fr': 'Phys-Chimie', 'ar': 'فيزياء-كيمياء', 'en': 'Phys-Chem'},
  'subject.sn': {'fr': 'Sc. nat.', 'ar': 'علوم طبيعية', 'en': 'Biology'},
  'subject.arabic': {'fr': 'Arabe', 'ar': 'اللغة العربية', 'en': 'Arabic'},
  'subject.islamic': {'fr': 'Éd. islamique', 'ar': 'التربية الإسلامية', 'en': 'Islamic ed.'},
  'subject.tashri': {'fr': 'Droit islamique', 'ar': 'التشريع الإسلامي', 'en': 'Islamic law'},
  'subject.tafsir': {'fr': 'Commentaire du Coran', 'ar': 'التعليق على القرآن', 'en': "Qur'an commentary"},
  'subject.histgeo': {'fr': 'Hist-Géo', 'ar': 'التاريخ والجغرافيا', 'en': 'Hist-Geo'},
  'subject.philo': {'fr': 'Philosophie', 'ar': 'الفلسفة', 'en': 'Philosophy'},
  'video.figure': {'fr': 'Schéma', 'ar': 'رسم توضيحي', 'en': 'Diagram'},
  'subject.french': {'fr': 'Français', 'ar': 'الفرنسية', 'en': 'French'},
  'subject.english': {'fr': 'Anglais', 'ar': 'الإنجليزية', 'en': 'English'},
  'chapter.practice': {'fr': 'S\'entraîner', 'ar': 'تدرب', 'en': 'Practice'},
  'chapter.examples': {'fr': 'Exercices types', 'ar': 'تمارين نموذجية', 'en': 'Typical exercises'},
  'mastery': {'fr': 'maîtrise', 'ar': 'إتقان', 'en': 'mastery'},
  'quiz.pick': {'fr': 'Choisis un chapitre', 'ar': 'اختر فصلا', 'en': 'Pick a chapter'},
  'quiz.next': {'fr': 'Question suivante', 'ar': 'السؤال التالي', 'en': 'Next question'},
  'quiz.right': {'fr': 'Bravo, c\'est juste !', 'ar': 'أحسنت، إجابة صحيحة!', 'en': 'Well done, that\'s right!'},
  'quiz.wrong': {'fr': 'Pas tout à fait. Voici la solution :', 'ar': 'ليس تماما. إليك الحل:', 'en': 'Not quite. Here is the solution:'},
  'quiz.score': {'fr': 'Score', 'ar': 'النتيجة', 'en': 'Score'},
  'from_book': {'fr': 'Du manuel', 'ar': 'من الكتاب المدرسي', 'en': 'From the textbook'},
  'quiz.book': {'fr': 'Questions tirées du manuel IPN, dans un ordre nouveau à chaque fois.', 'ar': 'أسئلة مأخوذة من كتاب المعهد التربوي الوطني، بترتيب جديد في كل مرة.', 'en': 'Questions from the IPN textbook, in a new order each time.'},
  'quiz.new': {'fr': 'Chaque question est nouvelle et vérifiée par le moteur.', 'ar': 'كل سؤال جديد ويتحقق منه المحرك.', 'en': 'Every question is new and checked by the engine.'},
  'plan.days': {'fr': 'jours avant le bac', 'ar': 'يوما قبل الباكالوريا', 'en': 'days before the bac'},
  'plan.today': {'fr': 'Aujourd\'hui, travaille :', 'ar': 'اليوم، راجع:', 'en': 'Today, work on:'},
  'plan.date': {'fr': 'Date du bac', 'ar': 'تاريخ الباكالوريا', 'en': 'Bac date'},
  'plan.readiness': {'fr': 'Préparation', 'ar': 'الجاهزية', 'en': 'Readiness'},
  'plan.why': {
    'fr': 'Ton chapitre le moins maîtrisé dans chaque matière.',
    'ar': 'الفصل الأقل إتقانا لديك في كل مادة.',
    'en': 'Your weakest chapter in each subject.',
  },
  'lang': {'fr': 'Langue', 'ar': 'اللغة', 'en': 'Language'},
  'lesson': {'fr': 'Leçon', 'ar': 'الدرس', 'en': 'Lesson'},
  'in.attach': {'fr': 'Photo ou PDF', 'ar': 'صورة أو PDF', 'en': 'Photo or PDF'},
  'in.camera': {'fr': 'Photographier un exercice', 'ar': 'صور تمرينا', 'en': 'Take a photo of an exercise'},
  'in.gallery': {'fr': 'Choisir une image', 'ar': 'اختر صورة', 'en': 'Pick an image'},
  'in.pdf': {'fr': 'Ouvrir un PDF (sujet, cours…)', 'ar': 'افتح ملف PDF (موضوع، درس…)', 'en': 'Open a PDF (exam, course…)'},
  'in.ocr_note': {'fr': 'Texte en français ou en anglais', 'ar': 'نص بالفرنسية أو الإنجليزية', 'en': 'Text in French or English'},
  'hw.title': {'fr': 'Écrire à la main', 'ar': 'اكتب بخط يدك', 'en': 'Write by hand'},
  'hw.note': {'fr': 'Reconnaissance sur le téléphone', 'ar': 'التعرف على الخط في الهاتف', 'en': 'Recognized on the phone'},
  'hw.need_model': {'fr': "Pour reconnaître l'écriture, le téléphone doit télécharger une fois le modèle de cette langue (environ 20 Mo). Ensuite, tout marche sans internet.", 'ar': 'للتعرف على الخط يجب تنزيل نموذج هذه اللغة مرة واحدة (حوالي 20 ميغابايت). بعد ذلك يعمل كل شيء دون إنترنت.', 'en': 'To read handwriting, the phone needs to download this language\'s model once (about 20 MB). After that, everything works offline.'},
  'hw.failed': {'fr': 'Téléchargement impossible : vérifie la connexion puis réessaie.', 'ar': 'تعذر التنزيل: تحقق من الاتصال ثم أعد المحاولة.', 'en': 'Download failed: check the connection and try again.'},
  'hw.download': {'fr': 'Télécharger le modèle', 'ar': 'نزّل النموذج', 'en': 'Download the model'},
  'hw.hint': {'fr': 'Écris ton exercice sur une ligne, puis choisis la bonne lecture.', 'ar': 'اكتب تمرينك في سطر واحد ثم اختر القراءة الصحيحة.', 'en': 'Write your exercise on one line, then pick the right reading.'},
  'hw.nothing': {'fr': "Je n'ai rien reconnu : écris plus grand, sur une seule ligne.", 'ar': 'لم أتعرف على شيء: اكتب بخط أكبر وفي سطر واحد.', 'en': 'Nothing recognised: write bigger, on one line.'},
  'hw.error': {'fr': 'La reconnaissance a échoué :', 'ar': 'فشل التعرف على الخط:', 'en': 'Recognition failed:'},
  'hw.clear': {'fr': 'Effacer', 'ar': 'امسح', 'en': 'Clear'},
  'hw.undo': {'fr': 'Annuler', 'ar': 'تراجع', 'en': 'Undo'},
  'hw.use': {'fr': 'Utiliser', 'ar': 'استعمل', 'en': 'Use'},
  'in.pdf_pick': {'fr': 'Choisis l\'exercice', 'ar': 'اختر التمرين', 'en': 'Pick the exercise'},
  'in.pdf_none': {'fr': 'Aucune formule trouvée dans ce PDF (est-ce un scan ?).', 'ar': 'لم يتم العثور على أي صيغة في هذا الملف (هل هو مسح ضوئي؟).', 'en': 'No formula found in this PDF (is it a scan?).'},
  'in.ocr_none': {'fr': 'Je n\'ai pas pu lire de texte sur cette image.', 'ar': 'لم أتمكن من قراءة نص في هذه الصورة.', 'en': 'I could not read any text in this image.'},
  'in.check': {'fr': 'Vérifie le texte lu avant d\'envoyer.', 'ar': 'تحقق من النص المقروء قبل الإرسال.', 'en': 'Check the text before sending.'},
  'in.voice': {'fr': 'Dicter', 'ar': 'إملاء', 'en': 'Dictate'},
  'in.voice_pack': {'fr': "Ce téléphone ne reconnaît pas cette langue hors ligne (souvent le cas de l'arabe) et la dictée en ligne n'a pas répondu : vérifie la connexion. Pour le français hors ligne : Paramètres → Google → Voix → Reconnaissance hors connexion → français.", 'ar': 'هذا الهاتف لا يتعرف على هذه اللغة دون إنترنت (وهذا حال العربية غالبا)، ولم يستجب الإملاء عبر الإنترنت: تحقق من الاتصال. وللفرنسية دون إنترنت: الإعدادات ← Google ← الصوت ← التعرف على الكلام دون اتصال ← الفرنسية.', 'en': "This phone cannot recognise this language offline (often the case for Arabic) and online dictation did not answer: check the connection. For French offline: Settings → Google → Voice → Offline speech recognition → French."},
  'in.voice_none': {'fr': 'Je n\'ai rien entendu. Sur certains téléphones, il faut installer la langue pour la dictée hors ligne.', 'ar': 'لم أسمع شيئا. في بعض الهواتف يجب تثبيت اللغة للإملاء دون إنترنت.', 'en': 'I heard nothing. On some phones the language must be installed for offline dictation.'},
  'in.unavailable': {'fr': 'Indisponible sur cet appareil.', 'ar': 'غير متاح على هذا الجهاز.', 'en': 'Not available on this device.'},
  'lesson.guided': {'fr': 'Suivre la leçon guidée (exemples + exercices)', 'ar': 'تابع الدرس الموجه (أمثلة + تمارين)', 'en': 'Follow the guided lesson (examples + exercises)'},
  'lesson.learn': {'fr': 'Apprendre', 'ar': 'تعلم', 'en': 'Learn'},
  'lesson.course': {'fr': 'Le cours', 'ar': 'الدرس', 'en': 'The lesson'},
  'lesson.simpler': {'fr': 'Autrement dit', 'ar': 'بعبارة أبسط', 'en': 'In other words'},
  'lesson.ask': {'fr': 'Tu as compris ?', 'ar': 'هل فهمت؟', 'en': 'Did you understand?'},
  'lesson.yes': {'fr': 'Oui, j\'ai compris', 'ar': 'نعم، فهمت', 'en': 'Yes, I got it'},
  'lesson.no': {'fr': 'Pas encore', 'ar': 'ليس بعد', 'en': 'Not yet'},
  'lesson.see_example': {'fr': 'Voir un exemple', 'ar': 'شاهد مثالا', 'en': 'See an example'},
  'lesson.example': {'fr': 'Exemple résolu pas à pas', 'ar': 'مثال محلول خطوة بخطوة', 'en': 'Worked example, step by step'},
  'video.title': {'fr': 'Leçon en vidéo', 'ar': 'الدرس بالفيديو', 'en': 'Video lesson'},
  'video.watch': {'fr': 'Regarder en vidéo', 'ar': 'شاهد الدرس فيديو', 'en': 'Watch as a video'},
  'video.end': {'fr': 'À toi de jouer !', 'ar': 'الآن دورك!', 'en': 'Your turn!'},
  'video.end_sub': {'fr': 'Quelques exercices pour vérifier que tu as compris.', 'ar': 'بعض التمارين للتأكد من أنك فهمت.', 'en': 'A few exercises to check you understood.'},
  'lesson.try': {'fr': 'À moi d\'essayer', 'ar': 'دوري لأحاول', 'en': 'Let me try'},
  'lesson.another': {'fr': 'Un autre exemple', 'ar': 'مثال آخر', 'en': 'Another example'},
  'lesson.explain_again': {'fr': 'Réexplique-moi autrement', 'ar': 'اشرح لي بطريقة أخرى', 'en': 'Explain it another way'},
  'lesson.exercise': {'fr': 'Exercice', 'ar': 'تمرين', 'en': 'Exercise'},
  'lesson.finish': {'fr': 'Terminer la leçon', 'ar': 'إنهاء الدرس', 'en': 'Finish the lesson'},
  'lesson.good': {'fr': 'Bravo ! Tu maîtrises cette leçon.', 'ar': 'أحسنت! أنت تتقن هذا الدرس.', 'en': 'Well done! You master this lesson.'},
  'lesson.review': {'fr': 'Encore un petit effort : revoyons l\'explication et refaisons des exercices.', 'ar': 'بقي جهد صغير: لنراجع الشرح ونعيد التمارين.', 'en': 'Almost there: let\'s review the explanation and practise again.'},
  'lesson.again': {'fr': 'Revoir et recommencer', 'ar': 'المراجعة وإعادة المحاولة', 'en': 'Review and try again'},
  'lesson.next': {'fr': 'Leçon suivante', 'ar': 'الدرس التالي', 'en': 'Next lesson'},
  'lesson.chapter_done': {'fr': 'Chapitre terminé', 'ar': 'انتهى الفصل', 'en': 'Chapter done'},
  'lesson.done_count': {'fr': 'leçons faites', 'ar': 'دروس منجزة', 'en': 'lessons done'},
  'speak': {'fr': 'Écouter', 'ar': 'استمع', 'en': 'Listen'},
  'loading': {'fr': 'Chargement du tuteur…', 'ar': 'تحميل المدرس…', 'en': 'Loading the tutor…'},
};

/// Hassaniya (`mey`) uses its own sentences where native speakers wrote them, Arabic otherwise.
String fallbackLang(String lang) => lang == 'mey' ? 'ar' : lang;

bool rtlLang(String lang) => lang == 'ar' || lang == 'mey';

/// Interface sentences in Hassaniya (assets/mey.json, from tools/hassaniya.py).
Map<String, String> meyUi = {};

String tr(String key, [String? lang]) {
  final l = lang ?? appLang.value;
  if (l == 'mey' && meyUi[key] != null) return meyUi[key]!;
  return _t[key]?[l] ?? _t[key]?[fallbackLang(l)] ?? _t[key]?['fr'] ?? key;
}

/// The language a question is written in, so the tutor answers in it: Arabic letters,
/// French or English words; otherwise the interface language.
String questionLang(String q, String fallback) {
  if (RegExp(r'[\u0600-\u06FF]').hasMatch(q)) return fallback == 'mey' ? 'mey' : 'ar';
  final w = q.toLowerCase();
  const fr = ['é', 'è', 'à', 'ç', 'calcul', 'dériv', 'deriv', 'résoud', 'resoud', 'résous', 'limite', 'étudi', 'etudi', 'quelle', 'trouve', 'déterminer', 'determiner', 'primitive', 'intégrale', 'integrale', 'équation', 'equation', ' de ', ' la ', ' le ', ' des ', 'pgcd', 'reste', 'suite'];
  const en = ['find', 'compute', 'solve', 'derivative', 'limit of', 'study', 'what', 'how', 'the ', 'integral', 'remainder', 'sequence', 'gcd'];
  final f = fr.where(w.contains).length, e = en.where(w.contains).length;
  if (f > e) return 'fr';
  if (e > f) return 'en';
  return fallback;
}

/// In a sentence with Arabic, keeps each formula (non-Arabic run with math in it) left to
/// right by wrapping it in Unicode isolates, so `[1 2 ; 3 4]` is not shown reversed.
String isolateMath(String s) {
  final arabic = RegExp(r'[؀-ۿݐ-ݿ]');
  if (!arabic.hasMatch(s)) return s;
  // The engine isolates its formulas already, with ": " or "»" inside; redo it here, where
  // prose punctuation is kept out and short formulas do not break.
  s = s.replaceAll(RegExp('[\u2066-\u2069]'), '');
  final out = StringBuffer();
  final run = StringBuffer();
  void flush() {
    final r = run.toString();
    final core = r.trim();
    // Math (letters, operators) reads left to right. Plain numbers, dates and prose
    // parentheses ("(14 أغسطس 1941،") stay in the Arabic flow, where brackets mirror.
    final open = '('.allMatches(core).length + '['.allMatches(core).length;
    final close = ')'.allMatches(core).length + ']'.allMatches(core).length;
    // ";" separates matrix rows and interval bounds ("[1 2 ; 3 4]", "]0 ; 2["); Arabic prose
    // uses "؛".
    if (RegExp(r'[A-Za-z=+*/^√∞πℝℂ{}|≡;]').hasMatch(core) && open == close) {
      // Prose punctuation at the edges ("«…» : T0 = …", "= 3.") stays in the Arabic flow;
      // inside the isolate it would be shown on the wrong side.
      const prose = '«»:،؛.,!"';
      var a = 0, b = r.length;
      while (a < b && (r[a] == ' ' || prose.contains(r[a]))) {
        a++;
      }
      while (b > a && (r[b - 1] == ' ' || prose.contains(r[b - 1]))) {
        b--;
      }
      var math = r.substring(a, b);
      // A short formula is one unit: no line break inside "20 N/m" or "m = 200 g".
      if (math.length <= 40) {
        math = math.replaceAll(' ', '\u00A0').replaceAll('/', '/\u2060');
      }
      out
        ..write(r.substring(0, a))
        ..write('\u2066')
        ..write(math)
        ..write('\u2069')
        ..write(r.substring(b));
    } else {
      out.write(r);
    }
    run.clear();
  }

  for (final ch in s.runes) {
    final c = String.fromCharCode(ch);
    if (arabic.hasMatch(c) || c == '،' || c == '؟') {
      flush();
      out.write(c);
    } else {
      run.write(c);
    }
  }
  flush();
  return out.toString();
}

/// Right to left if the text has Arabic letters, else left to right.
TextDirection textDir(String s) => RegExp(r'[\u0600-\u06FF]').hasMatch(s) ? TextDirection.rtl : TextDirection.ltr;
