# Devpost submission: MajorBacAI

- **Project name:** MajorBacAI
- **Tagline:** An offline tutor for the Mauritanian bac (maths, physics-chemistry, natural
  sciences) that teaches, solves step by step and checks every answer, on a 2 GB phone.
- **Themes:** AI in Education · Accessible Education
- **Track prizes to opt in:** Best AI in Education Project, Best Accessible Education Project
- **Ryze Submission ID:** RYZE-JNQVGP
- **Repository:** https://github.com/23092-ctrl/major_bac_AI
- **Video:** https://youtu.be/707umEBpTjw
- **Built with:** rust, flutter, dart, pytorch, google-colab, android, ffi

---

## Inspiration

In Mauritania, "major du bac" means the student ranked first in the whole country. Most
students preparing the bac don't have a tutor, a laptop or a steady internet connection, but
they do have a phone. The AI study apps they could use need the internet, and they rely on a
large language model that can make a calculation mistake and still sound sure of itself. In
math, a wrong answer stated with confidence is worse than no answer.

## What it does

MajorBacAI works with no connection at all, on a cheap phone. It covers the 7AS syllabus of
the official IPN textbooks: **maths, physics-chemistry and natural sciences** for Séries C
and D, and maths (plus natural sciences in LO) for the literary series LM and LO, including
the LO chapter on inheritance shares and Islamic measures. French, English, Arabic, Islamic
education, history-geography and philosophy get lessons and quizzes built only from the IPN
textbooks. Science lessons come with diagrams and graphs computed from their own formulas.

- **Solves.** A student types an exercise the way they would in their notebook, takes a photo
  of it, opens the PDF of a past paper, writes it by hand, or dictates it. "Étudier la fonction f(x) = (x² + 1)/(x − 1)",
  "احسب الدور الذاتي لنواس مرن كتلته m = 200 g وصلابة نابضه k = 20 N/m", "Croisement AaBb × aabb".
  The answer is written step by step as the bac expects it, with the curve when there is one,
  and marked **✓ verified**.
- **Teaches.** A roadmap per series and subject. Each lesson explains, asks "did you
  understand?", explains again more simply with worked examples if not, then gives exercises
  with new numbers every time. Below 2/3, back to the explanation.
- **Video lessons.** Any lesson plays as a video made on the phone: the voice reads each
  sentence as it lights up, then a worked example appears step by step. Offline, 0 MB.
- **Talks.** After an answer the student can ask "why?", "another example", "give me an
  exercise", "et si m = 500 g ?", or "I got 628 s", and the tutor checks it and names the
  slip ("check the units: g → kg").
- **Tests.** A mock bac per subject: up to 10 questions, 45 minutes, a mark out of 20, the
  corrections and the chapters to review.
- **The right languages.** Lessons and exercises are in the subject's official language (French
  for the sciences in C and D and maths in LM, Arabic in LO, as in the IPN books); explanations and the chat follow the
  student: Arabic, French or English.
  Explanations can be read aloud.
- **Hassaniya, from its speakers.** No AI model knows Hassaniya, so students and teachers
  translate the app's sentences themselves, one at a time, and send them in one tap; a script
  merges everyone's contributions by majority vote.
- **Online is optional.** With a connection, newer lessons can be downloaded. Nothing about
  the student is ever sent.

## How we built it

Two parts with clear roles: **a small model understands, an exact engine computes.**

1. **mathe, an exact math engine in Rust** (no dependencies). It works on exact rationals and
   covers the whole 7AS math syllabus: limits, function studies with variation tables,
   equations and inequalities, antiderivatives and integrals, differential equations,
   sequences, complex numbers and transformations, arithmetic, probability and sampling,
   matrices, vectors, conics, parametric curves. It writes each step in Arabic, French or
   English and checks every result numerically.
2. **Our own tutor model.** We wrote 480 phrasings of student questions and generated 250,000
   question → command pairs. The engine checked every one before it was kept. We trained our
   own tokenizer and a 5.2M-parameter transformer on a free Colab GPU, then wrote its
   inference engine in Rust: int8 weights, a KV cache allocated once, no allocation per
   token. It matches PyTorch to 2·10⁻⁶.
3. **A neural + symbolic tutor, by design.** A 5.2M model fits a cheap phone, but no model
   should be trusted to copy numbers into a calculation, and alone ours picks the right command
   for 67% of new phrasings. So the work is split: the model recognises the kind of exercise in
   three languages and student spelling; a keyword lexicon (editable by teachers, no
   retraining) and hand-written readers (about 1,700 lines of Rust) take the numbers, bounds
   and functions from the student's own text and route the standard school phrasings; the
   engine computes exactly and checks; a task check refuses any command that does not answer
   the question. Together: 97.5% correct with 0 wrong ✓ on 800 unseen phrasings.
4. **Physics, chemistry and genetics engines.** 64 relations of the syllabus, each written
   once per unknown in a text file teachers can edit. The engine reads the data from the
   student's sentence, converts the units, chains relations (L and C → T0 → f), does the
   numerical application and checks it against the other forms of the relation. Genetic crosses
   (independent, linked and sex-linked genes) are counted exactly.
5. **A Flutter app** calls everything through a C library on its own thread. Text recognition
   for photos and the PDF reader also run on the phone.

## Results

- 42 MB APK (32-bit phones) or 54 MB (64-bit), model, lessons, text and handwriting recognition
  and PDF reader included; 88–98 MB of memory on an Android emulator limited to 2 GB, in airplane mode.
- Understanding maths questions: 97.5% correct and no wrong ✓ on 800 phrasings never seen in
  training (through the whole app, judged on the answer), 96/96 on questions written like students and 69/69 on real questions. The model alone
  reached 67%: the hybrid design made the difference. Testing on real bac papers showed that
  the small model sometimes rewrote a long formula (ln(x+4) became ln(x)) while the engine
  verified the wrong equation; now the model only chooses the method and the formula is copied
  from the question.
- 86 lessons in 76 chapters across 9 subjects (16 with a diagram or graph); the build runs every example and exercise through
  the engine (234 commands) and stops if one fails.
- When the tutor misunderstands, it says so instead of giving a wrong answer: every number and
  function of the command must come from the question, and the command must do the task the
  question names (a remainder, a probability, asymptotes, a physical quantity). On blind sets
  of new questions, each measured once: before the task check 4% got a wrong ✓; after it,
  95%, 88% (sloppy student style) and 95% correct with no wrong ✓, the rest refused; a fifth
  set (50 questions, maths and physics, 3 languages) found 4% wrong ✓ again, now fixed. The 12
  questions that once fooled the app are checked before every build (`training/must_refuse.txt`).
## Challenges we ran into

- **Hassaniya.** We wanted the app in the language students speak at home. No dataset exists,
  and a strong AI model's attempt was judged wrong by a native speaker. Instead of shipping
  plausible-looking mistakes, we built a way for speakers to write it themselves.
- **Generalizing to new phrasings.** Our first model was 97% right on sentences like its
  training data but 58% on new ones. Error analysis showed it had memorized sentence patterns
  instead of keywords. More varied data took it to 67%. The router and the number rules took
  it to 94–96%.
- **Arabic.** The article disappears after "لـ" ("للمستقيم"), so keywords didn't match. In
  right-to-left text, formulas were displayed reversed until we wrapped them in Unicode
  isolates.
- **Exact math on a phone.** Limits like (√(x+1) − 1)/x at 0, or eˣ − x² at +∞, need
  dominant-term analysis, Taylor expansions and conjugates, all without floating-point
  answers.

## Accomplishments that we're proud of

A full bac function study, with its variation table, computed exactly and explained in Arabic,
on a phone in airplane mode, by a model and an engine we built ourselves.

## What we learned

A small model is enough when it does not have to do the math. Checking every answer matters
more than sounding fluent.

## What's next

- Testing with students in Nouakchott, on real low-end phones (so far: one real phone and the
  Android emulator).
- Hassaniya, the language most Mauritanian students actually speak: collecting the first
  contributions in schools. It is low-resource (written very little, no public corpus, and
  even large AI models get it wrong), so the community translation is the only honest way.
- Arabic text in photos (photo recognition reads Latin script today), and proofs
  ("montrer que…"), which the tutor does not handle yet.
- Fuller lessons for the text subjects, and a signed release on the Play Store.
