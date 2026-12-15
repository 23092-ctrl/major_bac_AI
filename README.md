# MajorBacAI

**An offline tutor for the Mauritanian bac, on a 2 GB phone: maths, physics-chemistry and
natural sciences solved and checked exactly, with diagrams and graphs, plus lessons and quizzes
for French, English, Arabic, Islamic education, history-geography and philosophy.**

"Major du bac" is what Mauritanians call the student ranked first in the country. MajorBacAI
helps every 7AS student get there: Séries C and D, and the literary series LM and LO. Students type, photograph or dictate an
exercise as they would write it in their notebook. The app solves it step by step, the way the
bac expects it written, and **checks every result**. It also teaches each chapter, talks about
the answer and sets mock exams. No internet, no account, no subscription.

**Demo video (1:48):** https://youtu.be/eEVI5XB-0vk · **Download the app:** [MajorBacAI 1.0.0 (APK)](https://github.com/23092-ctrl/major_bac_AI/releases/tag/v1.0.0)

## Why

Many students in Mauritania prepare the bac with a phone, little or no mobile data, and no
private lessons. AI tutors exist, but they need a connection and a large language model that
can get a calculation wrong without noticing. MajorBacAI makes the other choice: it is small
enough for a cheap phone, it works in airplane mode, it follows the **official IPN syllabus**,
and its math is computed exactly.

## What it does

- **Tutor.** "Étudier la fonction f(x) = (x² + 1)/(x − 1)" gives the domain, limits,
  asymptotes, f′, the variation table and the extrema. "احسب نهاية ln(x)/x عند +∞" gives the
  indeterminate form, the comparative-growth argument and the limit. Each answer carries a
  **✓ verified** badge.
- **Guided lessons.** For each chapter of the IPN 7AS syllabus (C, D, LM, LO), the app
  explains the lesson, then asks "Did you understand?". If not, it explains again more simply
  and shows worked examples. Then it gives exercises, with new numbers each time, checked by
  the engine. A score below 2/3 sends the student back to the explanation. "Explique-moi les
  limites" or "اشرح لي المشتقة" in the chat opens the right lesson.
- **Curves.** Function studies and tangents come with the curve of f and, for a tangent, the
  tangent line (asymptotes are given in the worked steps, not drawn).
- **Photo, PDF, handwriting, voice.** Take a photo of an exercise (text recognition on the
  phone, French and English), open a PDF (exam or course: its exercises are listed), write it
  with a finger (ML Kit digital ink, Latin or Arabic; the language model is downloaded once,
  about 20 MB, then works offline), or dictate. The text
  always lands in the input field, so the student can check it first. Explanations can be read
  aloud by the phone's own voice.
- **Quiz.** New multiple-choice questions every time, generated and solved by the engine. The
  wrong choices come from the same exercise with one number changed, so they look plausible.
  The full solution is shown after answering.
- **Physics-chemistry and natural sciences.** "Un solide de masse m = 200 g est accroché à un
  ressort de raideur k = 20 N/m. Calculer la période propre." The engine finds the relation
  among the 64 of the syllabus, converts the units, does the numerical application and checks
  it. Genetic crosses (Aa × Aa, AaBb × aabb, AB//ab, X^A X^a × X^a Y) give the gametes, the
  cross table and the exact proportions. Lessons cover all the chapters, including the geology
  of Mauritania.
- **Literary series.** Lettres modernes (maths in French) and Lettres originales (maths and
  natural sciences in Arabic) get their own chapters, from their IPN textbooks: second-degree
  equations and inequations with the sign table, and, for LO, the chapter « تنظيم المعطيات »:
  **inheritance shares** (common denominator, ʿawl, the remainder for the residuary heir,
  amounts and percentages; the shares themselves are given by the exercise, as in the book,
  never decided by the app) and **Islamic measures** (ṣāʿ, mudd, wasq, dirham, mithqāl, mīl…:
  exact ratios between them, the textbook's approximate values in kg, g and m).
- **French and English.** 20 chapters from the IPN 7AS textbooks (FR-7AS-M for C and D,
  FR-7AS-LM for Lettres modernes, ANG-7AS-M for C and D): text summary, discussion and essay,
  connectives, the books' themes (ICT, science, culture, committed literature, globalisation,
  citizenship, practical documents), and one English lesson per unit (causative, reported speech,
  question tags, modals…), each with multiple-choice questions.
- **Diagrams and graphs.** 16 science lessons show a figure (`tools/figures.py`): the curves are
  computed from the lessons' own formulas (RC charge, titration curve with pKa at
  half-equivalence, decay, projectile, oscillator, photoelectric effect…), the diagrams are drawn
  (inclined plane, Young's slits, energy levels, action potential, Punnett square, geological
  section). Video lessons show them too, with the caption read aloud.
- **Subjects taught in Arabic.** Arabic, Islamic education, history-geography and philosophy:
  18 chapters with a lesson and multiple-choice questions each, built only from the official
  IPN 7AS textbooks (summarised in our own words, nothing added): the UN and the Cold War, the
  liberation movements and Mauritania's independence (28 November 1960), the Arab League and the
  African Union, the geography of Mauritania (relief, population, economy), the schools of law,
  government and justice, inheritance (linked to the maths chapter), the philosophy exam method
  with the official marking grid, the Nahda and its literary schools, Arabic grammar and the
  poetic image. Each series gets the subjects of its own textbooks. These answers cannot be
  computed, so they carry no "verified" badge. The sira is left out because its text could not
  be extracted reliably.
- **Video lessons.** Every lesson plays as a video made on the phone, offline: the phone's voice
  reads the course sentence by sentence while it is highlighted, then the simpler explanation,
  then a worked example whose steps appear one by one, with pause, skip and speed. No video file,
  so nothing to download and every chapter in every language.
- **Conversation.** After an answer: "why?", "another example", "an exercise", "et si m = 500 g ?",
  or "J'ai trouvé : 628 s". The tutor checks the student's result and names the classic slip
  (units, a forgotten ½, a power of ten, the sign).
- **Mock bac.** One subject, up to 10 questions, 45 minutes, a mark out of 20, then the corrections and
  the chapters to review, each with its lesson.
- **My plan.** Days left before the bac, readiness, the weakest chapter of each subject, the
  last mock-bac marks.
- **Languages.** Lessons, exercises and quizzes use the subject's official language: French for
  the sciences in Séries C and D and maths in LM, Arabic for maths and natural sciences in LO,
  as in the IPN textbooks (`curriculum.dart` also lists the subjects always taught in Arabic). Explanations, solution
  steps and the chat follow the student: Arabic (right to left), French or English.
- **Online, optional.** With a connection, newer lessons can be downloaded from this repository.
  Nothing about the student is sent; everything else works in airplane mode.

## How it works

```
 "Calcule la dérivée de x² ln x"            (Arabic, French or English)
        │
        ▼
 ┌──────────────────────────┐   keywords (lexicon.txt) can force the command;
 │ Tutor model (ours)       │   rules read the numbers (bounds, n, p…)
 │ 5.2M-param transformer,  │──────────────► "derive x² ln x"
 │ int8, Rust inference     │
 └──────────────────────────┘
        │
        ▼
 ┌──────────────────────────┐
 │ mathe: exact math engine │  parse → compute exactly → explain each step
 │ (Rust, no dependencies)  │  → check the result numerically (✓)
 └──────────────────────────┘
        │
        ▼
 f'(x) = 2x·ln(x) + x  ✓   with the product rule written out
```

**The model understands; the engine computes.** A small model can misread a question, but it
never produces the math. Before the engine runs, the app checks the command against the
question: every number and every function (ln, eˣ, cos…) must come from the student's text,
exercise labels and years ("Exercice 2", "Bac 2022") are not data, and the parser refuses
leftover words. It also checks the task: a question that asks for a remainder, a probability, asymptotes, the
direction of a sequence or a physical quantity is answered only by a command that gives
exactly that, never by another verified calculation on its numbers ("PGCD = 1" for a
remainder, C(6, 6) for the probability of a 6). If a check fails, the app says it did not
understand. The answer card restates the exercise in the student's language, so a misreading
shows. Reviews found wrong answers still marked ✓; each one is fixed and kept in
`training/must_refuse.txt`, which the checks run before every build.

**Why a small model plus rules, and not a model alone.** This is a deliberate split of
the work. A 5.2M-parameter model fits on a 2 GB phone and answers in 60 ms, but alone it reads
the right command for only 66.9% of phrasings it has never seen, and no model of any size
should be trusted to copy numbers or bounds into a calculation. So each part does what it is
reliable at: the model recognises *what kind* of exercise it is in three languages and
student spelling; readers written by hand (`core/ffi/src/lib.rs`, about 1,700 lines) take the
numbers, bounds and functions straight from the student's text and route the standard school
phrasings (an urn, a percentage, "u₁₀", an integral "de 0 à π/2"); the engine computes exactly
and checks the result; and the task check refuses any command that does not answer the
question. Measured on 800 unseen phrasings: 66.9% model alone → 94.9% with the router and
rules → **97.5% correct through the whole app, with 0 wrong ✓**. The rules are not hidden
behind the model: they are why a wrong answer with a ✓ is rare, and every case that once
fooled the app is kept as a test.

- **`core/mathe`: exact math engine.** Hash-consed expression arena and exact rationals (no
  floating point in the results). It covers limits (dominant terms, Taylor, conjugate),
  function studies with variation tables, equations and inequalities (factors, eˣ and ln
  substitutions, numeric fallback marked ≈), antiderivatives and integrals (table, u′·f(u), by
  parts, rational fractions), differential equations, sequences, complex numbers and plane
  transformations, arithmetic, probability (urns with or without replacement, conditional
  probability) and sampling, statistics of a series, asymptotes, the direction of a sequence
  and any term of a recurrence, matrices, vectors, conics and
  parametric curves. Every sentence comes from `lang/{ar,fr,en}.txt`, so a teacher can edit
  it without touching code.
- **`training/`: our own model.** We wrote 480 phrasings of student questions and generated
  250,000 question → command pairs with student-style noise (missing accents, "stp",
  "Exercice 2 :"). The engine checked every pair. Then we trained our own tokenizer (BPE,
  2,048 tokens, digits never merged) and a 5.2M-parameter transformer on a free Colab GPU.
- **`core/tutor`: inference.** int8 weights, a KV cache allocated once and no allocation per
  generated token. It matches PyTorch to within 2·10⁻⁶ and runs a question in about 60 ms on
  a laptop CPU. A keyword router and numeric slot rules correct the model where small models
  are weak.
- **`app/`: Flutter app.** The engine runs on its own isolate through a C ABI
  (`core/ffi`, about 1 MB per architecture). Lessons are written in `tools/lessons.py` (FR,
  AR, EN), and the build runs every example and exercise through the engine.
  `tools/build_apk.sh` rebuilds everything in order.

## Measured

| | |
|---|---|
| APK size | 41 MB (32-bit phones) · 52 MB (64-bit), model, lessons, text and handwriting recognition and PDF reader included (handwriting added 5 – 8 MB) |
| Memory in use | about 100 MB at launch (Android 14 emulator limited to 2 GB, airplane mode) |
| Question → answer, 800 phrasings never seen in training | 66.9% model alone → 94.9% with router + rules (exact command) → **97.5% correct through the whole app, 0 wrong ✓**, 2.5% refused (`training/eval_tutor.py`: judged on the answer, through the same `ask` as the app) |
| New questions written to break it, sorted into correct ✓, **wrong ✓** (a verified answer to something else), refused (`tools/check_frozen.py`) | Five blind sets, each measured once when written and never tuned on: 45 questions before the task check: 71% correct, **4% wrong ✓**, 24% refused · 40 questions after it: 95% correct, 0 wrong ✓ · 40 questions in a sloppy student style ("proba", no accents): 88% correct, 0 wrong ✓, 12% refused · 40 more after fixing those gaps: 95% correct, 0 wrong ✓, 5% refused · 50 across maths and physics in 3 languages: 80% correct, **4% wrong ✓** (a distance with no "from rest" read, so g was made up; an integral whose bound π/2 the model read as π), 14% refused, plus a mean given only as 25/2. Those two wrong ✓ led to rules that read integral bounds and "from rest" from the text, and to physics relations that only fit their situation (no free fall without a fall). A review set of 55 found 11% wrong ✓ in combined events ("1 rouge et 1 verte", "au moins"); fixed. Small samples: read them as ±5–10 points |
| Questions written like students, never used for training | **96/96** (`training/student_questions.txt`, and `training/must_answer.txt`: maths questions with words physics also uses, "solutions", "vitesse", "graph", which must not be refused;: physics, genetics, inheritance, sequences, probability word problems, dictated equations) and **69/69** real questions; the 12 questions that once got a wrong ✓ are all refused (`training/must_refuse.txt`) |
| Tests | 50 Rust tests (maths, 64 physics-chemistry relations in 3 languages, genetics, inheritance, Islamic measures, every quiz family) and 15 app tests, all passing |
| Real bac papers | Lettres originales maths 2023 solved in full: the equations (including ln(x−3) + ln(x+4) = ln(4x−2), where x = −2 is rejected), the Islamic-measures exercise with the ratios quoted from Yaqut in the paper (6/6), and the function study. History-geography LO 2023 and LM 2022: the notions to define and the essay topics are in the lessons, except the European Union, which is not in the IPN textbook |
| Text subjects against the IPN annales (2015 – 2025) | Philosophy: the central concept of 14 of 15 LM exams and 14 of 17 LO ("Islamic thought") exams appears in the lessons. Arabic (literary series): sentence parsing, the poetic image, free-verse metres and the vocative, the most asked points, are covered |
| Lessons | 86 lessons in 76 chapters (9 subjects, 4 series), 16 with a diagram or graph, 39 of them (every maths, physics-chemistry and natural-science lesson) laid out as definitions, method, worked example, common mistakes and what to remember; the build runs all 234 example and exercise commands through the engine and checks every multiple-choice question |

**Honest limits.**
- The app was tested on one real phone (Redmi, Android 15) and on the Android emulator. On the
  phone, French dictation worked; Arabic dictation goes through the phone's own recognizer,
  which needs the phone's Arabic speech pack (or a connection) since we ship no Arabic speech
  model. Handwriting (Latin) was re-tested on the emulator on Dec 14: after the one-time
  model download it works in airplane mode ("2x=6" written with a finger was read first and
  solved ✓; it offers several readings, so an ambiguous "1" can come back as "I" and the
  student picks). Arabic handwriting uses the same recognizer but was not re-tested.
  Reading aloud uses the phone's offline voice (checked: the on-device English voice).
- Photo text recognition reads Latin script only (French, English, formulas); Arabic text in
  a photo is not recognized.
- The maths, physics-chemistry and natural-science lessons are laid out in full (definitions,
  method, example, mistakes); the text-subject lessons are still single summaries, and they
  have 3 or 4 questions per lesson, so a mock exam in tafsir has 8 questions, not 10.
- The model covers the command forms it was trained on. The conversation understands follow-ups
  (why, another example, check my answer, what if), not free chat. Proofs ("montrer que…") are
  not handled.
- Physics and chemistry are numerical applications of the course relations; explanations in
  words (justify, describe an experiment) and chemical kinetics are lessons only.
- **Hassaniya is not available yet.** It is a low-resource language: written very little, no
  public corpus, and even large AI models do not know it (sentences we drafted with one were
  judged wrong by a native speaker). So it comes from the people who speak it: in "My plan",
  **"Help translate the app into Hassaniya"** shows one sentence at a time (Arabic, with the
  French for context, most visible sentences first). Translations stay on the phone until the
  student sends them in one tap (WhatsApp, e-mail…). `tools/hassaniya.py collect *.json` merges
  everyone's files (the most frequent translation wins, ties are listed for a native speaker,
  translations that lose a formula are refused), then `apply` loads them; the language appears
  in the menu once sentences exist.
- Lesson updates have been tested against a local server; the public URL serves nothing until
  the repository is published.
- Text recognition on photos reads French and English; there is no offline Arabic model. On
  the emulator, a printed exercise was read correctly, apart from "ln" read as "In" (fixed
  automatically). Handwriting recognition needs its model downloaded once; on the emulator
  (no network) only the pad and the offline message were tested.
- Dictation uses the phone's own speech recognition. It works offline only if the language is
  installed on the phone.
- PDFs must contain text; scanned PDFs are images and give no exercises.
- Text subjects: the lessons summarise the IPN textbooks; checked against the annales, they
  cover the concepts asked, not every text or every answer. Lettres originales has two
  exams from the Islamic-education book, Islamic law and Qur'an commentary: the app teaches
  them as two subjects; the commentary covers Surat al-Ahqaf and Surat Muhammad from the
  book's overall meaning (verses are not quoted), and hudud, qisas and usul al-fiqh, asked in
  older papers but not in the current book, are not covered. The sira is not covered. Handwritten answers are not marked.
- French and English follow the books we have: French for C, D and Lettres modernes, English
  for C and D only; Lettres originales has no French or English yet, and the English book was
  read by OCR (scanned pages). Essays and summaries are taught, not marked.
- Video lessons are read by the phone's voice; real recorded videos are not included.

## Try it

- **Android:** install the APK from Releases (`arm64-v8a` for most phones, `armeabi-v7a`
  for older 32-bit phones), then turn on airplane mode and ask.
- **Engine from the terminal:**
  ```sh
  cd core
  cargo run -q --release --bin mathe -- study "(x^2+1)/(x-1)" fr
  cargo run -q --release --bin mathe -- run "solvec z^3 + (1 - i)z^2 + (3 - 2i)z - 5 - 5i = 0" en
  cargo test
  ```

## Build

Tested with Rust 1.100.1 (any Rust ≥ 1.85 builds it: the crates use edition 2024), Flutter
3.44.2, Android NDK, Python 3 for the build checks.

```sh
cd core && cargo build --release            # engine, tutor, C library
tools/build_android.sh                      # Android libraries (rustup + NDK)
cd app && flutter build apk --release --split-per-abi
```

Training (see `training/colab_train.ipynb`): `gen_intents.py` → `tokenizer.py` →
`train.py` (Colab T4, about 50 minutes) → `train.py --export` writes `tutor.mbai`.

## Credits

- Built from scratch during Ryze Hacks 2026 (December 10–17).
- The syllabus structure follows the official 7AS textbooks of the Institut Pédagogique
  National (IPN, koutoubi.mr). We used them and the bac annals only to check coverage and to
  test. None of their text or exercises is in this repository or in the training data.
- Tools: Rust, PyTorch (training only), Flutter, Google Colab. No third-party language model
  is used: the tokenizer, the model and its inference engine are ours.
- Built with help from Claude Code (Anthropic's Claude), directed, reviewed and tested by the
  author.

## License

MIT, see [LICENSE](LICENSE).
