//! C ABI for the Flutter app. Every function takes and returns UTF-8 C strings; results are
//! JSON objects. Strings returned by the library must be freed with `mb_free`.
//!
//! `{"ok":true,"call":"…","question":"…","steps":["…"],"answer":"…","verified":true}`
//! `{"ok":false,"call":"…","error":"Parse(3)"}`

use mathe::exercises::json_str;
use mathe::{Lang, Worked};
use std::ffi::{CStr, CString, c_char};
use std::panic::{AssertUnwindSafe, catch_unwind};

/// The loaded tutor: model, its working memory and the keyword router.
pub struct Tutor {
    model: tutor::Model,
    state: tutor::State,
    router: tutor::Router,
}

impl Tutor {
    /// The tutor from a model file's bytes.
    pub fn load(bytes: &[u8]) -> Option<Tutor> {
        let model = tutor::Model::load(bytes).ok()?;
        let state = tutor::State::new(&model);
        Some(Tutor { model, state, router: tutor::Router::default() })
    }
}

fn text(p: *const c_char) -> String {
    if p.is_null() {
        return String::new();
    }
    // SAFETY: the caller passes a valid NUL-terminated string (checked non-null above).
    unsafe { CStr::from_ptr(p) }.to_string_lossy().into_owned()
}

fn out(s: String) -> *mut c_char {
    CString::new(s.replace('\0', " ")).map_or(std::ptr::null_mut(), CString::into_raw)
}

fn lang(p: *const c_char) -> Lang {
    Lang::from_code(&text(p)).unwrap_or(Lang::Fr)
}

pub fn worked_json(call: &str, r: Result<Worked, mathe::MathError>) -> String {
    match r {
        Ok(w) => {
            let steps: Vec<String> = w.steps.iter().map(|s| json_str(s)).collect();
            format!(
                "{{\"ok\":true,\"call\":{},\"question\":{},\"steps\":[{}],\"answer\":{},\"verified\":{}}}",
                json_str(call),
                json_str(&w.question),
                steps.join(","),
                json_str(&w.answer),
                w.verified
            )
        }
        Err(e) => format!("{{\"ok\":false,\"call\":{},\"error\":{}}}", json_str(call), json_str(&format!("{e:?}"))),
    }
}

fn guarded(f: impl FnOnce() -> String) -> *mut c_char {
    out(catch_unwind(AssertUnwindSafe(f)).unwrap_or_else(|_| "{\"ok\":false,\"call\":\"\",\"error\":\"Internal\"}".into()))
}

/// Loads the tutor model from a `.mbai` file. Returns null if the file is missing or invalid.
#[unsafe(no_mangle)]
pub extern "C" fn mb_load(path: *const c_char) -> *mut Tutor {
    let path = text(path);
    let Ok(bytes) = std::fs::read(&path) else { return std::ptr::null_mut() };
    match tutor::Model::load(&bytes) {
        Ok(model) => {
            let state = tutor::State::new(&model);
            Box::into_raw(Box::new(Tutor { model, state, router: tutor::Router::default() }))
        }
        Err(_) => std::ptr::null_mut(),
    }
}

/// A student's question → the command (tutor) → the worked answer (engine).
/// Without a model (`t` null), the question must already be a command.
#[unsafe(no_mangle)]
pub extern "C" fn mb_ask(t: *mut Tutor, question: *const c_char, lang_code: *const c_char) -> *mut c_char {
    let (q, l) = (text(question), lang(lang_code));
    // SAFETY: `t` comes from `mb_load` and is used by one thread at a time (the app's
    // engine isolate).
    let t = if t.is_null() { None } else { Some(unsafe { &mut *t }) };
    guarded(|| {
        let (call, w) = ask(t, &q, l);
        worked_json(&call, w)
    })
}

/// The command for a question and its worked answer: a command typed as is, then physics,
/// inheritance and measures, genetics, then the tutor model (with the question's formula).
pub fn ask(t: Option<&mut Tutor>, q: &str, l: Lang) -> (String, Result<Worked, mathe::MathError>) {
    let (call, w) = ask_inner(t, q, l);
    // "Calculer f'(4)": the derivative, then its value at 4 (f'(x) alone is not the answer).
    if let (Some(a), Ok(d)) = (derivative_point(q), &w) {
        if call.starts_with("derive ") {
            let at = d.answer.split_once(" = ").map(|(_, r)| r.trim()).and_then(|r| mathe::run(&format!("value {r} at {a}"), l).ok());
            return match at {
                Some(v) => {
                    let mut steps = d.steps.clone();
                    steps.extend(v.steps);
                    let answer = format!("{} ; {}", d.answer, v.answer.replacen("f(", "f'(", 1));
                    (call, Ok(Worked { question: d.question.clone(), steps, answer, verified: d.verified && v.verified }))
                }
                None => (call, Err(mathe::MathError::Unsupported)),
            };
        }
    }
    (call, w)
}

/// "f'(4)", "g'(-1)", "f'(π/4)", or "la dérivée … en x = 2": the point where a derivative is
/// asked.
fn derivative_point(q: &str) -> Option<String> {
    let q = q.replace('’', "'");
    let point = |s: &str| {
        let s = s.trim().replace(',', ".").replace("pi", "π");
        (!s.is_empty() && s != "x" && s.chars().all(|c| c.is_ascii_digit() || matches!(c, '-' | '.' | '/' | 'π' | '+' | '*'))).then_some(s)
    };
    q.match_indices("'(").find_map(|(i, _)| {
        // Any one-letter function: f'(2), g'(2), v'(2) (not "l'(" of a French article).
        let mut back = q[..i].chars().rev();
        let name_ok = back.next().is_some_and(|c| c.is_ascii_alphabetic() && c != 'l') && !back.next().is_some_and(char::is_alphanumeric);
        point(q[i + 2..].split_once(')')?.0).filter(|_| name_ok)
    }).or_else(|| {
        // "dérivée de … en x = π/4", "derivative … at x = 2", "المشتقة … عند x = 1".
        let low = q.to_lowercase();
        if !["dérivée", "derivee", "derivative", "مشتق"].iter().any(|w| low.contains(w)) {
            return None;
        }
        ["en x =", "en x=", "at x =", "at x=", "عند x =", "عند x=", "au point x =", "au point d'abscisse"].iter().find_map(|k| {
            let i = low.find(k)? + k.len();
            point(low[i..].split([' ', '?', ',', ';', '؟']).find(|s| !s.is_empty())?)
        })
    })
}

/// Numbers written in the text, decimal comma or point ("4, 8, 10" is three numbers, "0,3" one).
fn numbers_in(t: &str) -> Vec<String> {
    let c: Vec<char> = t.chars().collect();
    let mut out = Vec::new();
    let mut i = 0;
    while i < c.len() {
        if c[i].is_ascii_digit() && (i == 0 || !(c[i - 1].is_alphanumeric() || c[i - 1] == '^' || c[i - 1] == '_')) {
            let neg = i > 0 && c[i - 1] == '-' && (i < 2 || !c[i - 2].is_alphanumeric());
            let mut n = String::from(if neg { "-" } else { "" });
            while i < c.len() && (c[i].is_ascii_digit() || (matches!(c[i], ',' | '.') && c.get(i + 1).is_some_and(char::is_ascii_digit) && !n.contains('.'))) {
                n.push(if c[i] == ',' { '.' } else { c[i] });
                i += 1;
            }
            out.push(n);
        } else {
            i += 1;
        }
    }
    out
}

/// School exercises named in words: "6!", "moyenne de la série 4, 8, 10", "P(A|B) sachant
/// P(A∩B) = 0,3 et P(B) = 0,6", "somme des entiers de 1 à 50", "reste de 3^20 par 7".
fn school_words(q: &str) -> Option<String> {
    let low = q.to_lowercase();
    let has = |ks: &[&str]| ks.iter().any(|k| low.contains(k));
    // n! (not "n != 0"), "factorielle de n".
    let c: Vec<char> = q.chars().collect();
    for i in 1..c.len() {
        if c[i] == '!' && c[i - 1].is_ascii_digit() && c.get(i + 1) != Some(&'=') {
            let start = (0..i).rev().take_while(|&j| c[j].is_ascii_digit()).last()?;
            if start == 0 || !c[start - 1].is_alphanumeric() {
                return Some(format!("fact {}", c[start..i].iter().collect::<String>()));
            }
        }
    }
    // "15 % de 240", "15 % of 240", "15 % من 240": two numbers, a percentage of a quantity.
    if let Some(i) = low.find('%') {
        let after = low[i + 1..].trim_start();
        let of = ["de ", "d'", "des ", "of ", "من "].iter().any(|w| after.starts_with(w));
        let nums = numbers_in(&low);
        let before = low[..i].trim_end();
        if of && nums.len() == 2 && before.ends_with(nums[0].replace('.', ",").as_str()) | before.ends_with(nums[0].as_str()) && !has(&["proba", "احتمال", "binom"]) {
            return Some(format!("percent {} {}", nums[0], nums[1]));
        }
    }
    if has(&["factorielle", "factorial", "عاملي"]) {
        if let [n] = numbers_in(&low).as_slice() {
            return Some(format!("fact {n}"));
        }
    }
    // A statistical series.
    if has(&["moyenne", "mean", "average", "variance", "écart-type", "ecart-type", "écart type", "standard deviation", "الوسط الحسابي", "المتوسط", "التباين", "الانحراف المعياري"])
        && has(&["série", "serie", "series", "valeurs", "values", "notes", "marks", "السلسلة", "سلسلة", "القيم", "العلامات", "النقاط"])
        && !q.contains("f(")
    {
        let from = ["série", "serie", "series", "valeurs", "values", "notes", "marks", "السلسلة", "سلسلة", "القيم", "العلامات", "النقاط"].iter().filter_map(|k| low.find(k)).min()?;
        let xs = numbers_in(&low[from..]);
        if xs.len() >= 2 {
            return Some(format!("stats {}", xs.join(", ")));
        }
    }
    // "mean of 2, 4, 9", "moyenne de 12, 15 et 18": a list of numbers right after the word.
    if has(&["moyenne", "mean", "average", "الوسط الحسابي", "متوسط"]) && !q.contains(['(', '=', '[']) {
        let at = ["moyenne", "mean", "average", "الوسط الحسابي", "متوسط"].iter().filter_map(|k| low.find(k).map(|i| i + k.len())).min()?;
        let tail = &low[at..];
        let xs = numbers_in(tail);
        let words = tail.split(|c: char| !c.is_alphabetic()).filter(|w| w.chars().count() > 1).count();
        // Only numbers: "moyenne de 3x + 7 entre 2 et 3" is the mean value of a function.
        let formula = tail.contains(['+', '*', '/', '^', '²']) || tail.split(|c: char| !c.is_alphanumeric()).any(|w| w.len() <= 3 && w.chars().any(|c| matches!(c, 'x' | 't' | 'n')) && w.chars().any(|c| c.is_ascii_digit() || w.len() == 1));
        if xs.len() >= 3 && words <= 4 && !formula {
            return Some(format!("stats {}", xs.join(", ")));
        }
    }
    // P(A|B) from P(A∩B) and P(B), or P(B) from P(A∩B) and P(A|B).
    let compact: String = low.chars().filter(|c| !c.is_whitespace()).collect();
    let val = |key: &str| compact.find(key).and_then(|i| numbers_in(&compact[i + key.len()..]).into_iter().next());
    let ab = ["p(a∩b)=", "p(anb)=", "p(aetb)=", "p(aandb)="].iter().find_map(|k| val(k));
    let a_given_b = ["p(a|b)=", "p_b(a)=", "pb(a)="].iter().find_map(|k| val(k));
    if let (Some(ab), Some(agb)) = (&ab, &a_given_b) {
        if compact.contains("p(b)") && val("p(b)=").is_none() {
            return Some(format!("condb {ab} ; {agb}"));
        }
    }
    if has(&["sachant", "given", "conditionn", "الشرطي", "p(a|b)", "p_b(a)", "pb(a)"]) {
        if let (Some(ab), Some(b)) = (ab, val("p(b)=")) {
            return Some(format!("cond {ab} ; {b}"));
        }
    }
    // V(X) from E(X) and E(X²).
    if let (Some(e), Some(e2)) = (val("e(x)="), ["e(x²)=", "e(x^2)=", "e(x2)="].iter().find_map(|k| val(k))) {
        if has(&["variance", "v(x)", "التباين", "écart", "ecart", "σ"]) {
            return Some(format!("varx {e} ; {e2}"));
        }
    }
    // "X suit B(10 ; 0,3)", "X ~ B(10, 0.3)": P(X = k).
    if let Some(i) = low.match_indices("b(").map(|(i, _)| i).find(|&i| !low[..i].chars().next_back().is_some_and(char::is_alphanumeric)) {
        let inside: String = low[i + 2..].split(')').next().unwrap_or("").chars().filter(|c| !c.is_whitespace()).collect();
        let inside = inside.as_str();
        let parts: Vec<String> = inside.split(';').flat_map(|p| if inside.contains(';') { vec![p.to_string()] } else { p.split(',').map(str::to_string).collect() }).collect();
        let event = val("p(x=").or_else(|| ["vaille", "égale", "egale", "equals", "تساوي"].iter().find_map(|k| low.find(k).and_then(|j| numbers_in(&low[j..]).into_iter().next())));
        if let ([n, p], Some(k)) = (parts.as_slice(), event) {
            let p = p.replace(',', ".");
            if n.parse::<u32>().is_ok() && p.parse::<f64>().is_ok_and(|p| (0.0..=1.0).contains(&p)) {
                return Some(format!("binom {n} {p} {k}"));
            }
        }
    }
    // "60 % des élèves sont des filles ; on choisit 3 élèves au hasard ; exactement 2 filles":
    // independent choices (the bac's usual reading), B(n, p).
    if let Some(pct) = low.find('%').and_then(|i| low[..i].split_whitespace().last().map(|n| n.replace(',', ".")).filter(|n| n.parse::<f64>().is_ok())) {
        let n = ["choisit", "choisir", "prend", "interroge", "choose", "chosen", "picks", "نختار", "اخترنا"].iter().find_map(|k| low.find(k).and_then(|j| numbers_in(&low[j..]).into_iter().next()));
        let k = ["exactement", "exactly", "بالضبط"].iter().find_map(|k| low.find(k).and_then(|j| numbers_in(&low[j..]).into_iter().next()));
        let bounded = has(&["au moins", "au plus", "at least", "at most", "على الأقل", "على الأكثر"]);
        if let (Some(n), Some(k), false) = (n, k, bounded) {
            if has(&["proba", "probability", "احتمال"]) {
                return Some(format!("binom {n} {}/100 {k}", pct));
            }
        }
    }
    // The sum of the integers from a to b, or 1 + 2 + … + n.
    if has(&["somme des entiers", "sum of the integers", "sum of integers", "مجموع الأعداد", "مجموع الاعداد"]) {
        if let [a, b] = numbers_in(&low).as_slice() {
            return Some(format!("sum k from {a} to {b}"));
        }
    }
    let compact: String = low.chars().filter(|c| !c.is_whitespace()).collect();
    if let Some(i) = compact.find("1+2+").filter(|_| compact.contains("...") || compact.contains('…')) {
        let tail = &compact[i..];
        let n = tail.rsplit(['+']).next().map(|t| t.chars().take_while(char::is_ascii_digit).collect::<String>()).filter(|n| !n.is_empty())?;
        return Some(format!("sum k from 1 to {n}"));
    }
    // uₙ₊₁ = f(uₙ) with u₀ given: "U0 = 2 et Un+1 = 3Un - 2. Calculer U3".
    if let Some(cmd) = recurrence_words(q) {
        return Some(cmd);
    }
    // The remainder of a^n (or a) divided by m.
    if has(&["reste", "remainder", "باقي"]) && has(&[" par ", "divided by", " by ", "على"]) {
        let after = ["divided by", " par ", " by ", "على"].iter().filter_map(|k| low.rfind(k).map(|i| i + k.len())).max()?;
        let m = numbers_in(&low[after..]).into_iter().next()?;
        let before = &compact[..compact.find(&format!("{m}")).unwrap_or(compact.len())];
        if let Some(i) = before.rfind('^') {
            let base: String = before[..i].chars().rev().take_while(char::is_ascii_digit).collect::<Vec<_>>().into_iter().rev().collect();
            let exp: String = before[i + 1..].trim_start_matches('(').chars().take_while(char::is_ascii_digit).collect();
            if !base.is_empty() && !exp.is_empty() {
                return Some(format!("powmod {base} {exp} {m}"));
            }
        } else if let [a, b] = numbers_in(&low).as_slice() {
            // "le reste de la division euclidienne de 47 par 5": a number, no power.
            if b == &m && !a.contains('.') {
                return Some(format!("euclid {a} {m}"));
            }
        }
    }
    None
}

/// A recurrence as written: "Un+1 = 3Un - 2", "u(n+1) = 2u(n) + 3", "u_{n+1} = …", with
/// "U0 = 2" and an asked term "Calculer U3" (the explicit form when no term is asked).
fn recurrence_words(q: &str) -> Option<String> {
    let mut t = q.to_lowercase().replace(['{', '}', '_'], "");
    for op in ["+", "-", "=", "*", "/", "(", ")"] {
        while t.contains(&format!(" {op}")) || t.contains(&format!("{op} ")) {
            t = t.replace(&format!(" {op}"), op).replace(&format!("{op} "), op);
        }
    }
    let mut t = t.replace("(n+1)", "n+1").replace("(n)", "n").replace("ₙ₊₁", "n+1").replace('ₙ', "n");
    for (k, c) in "₀₁₂₃₄₅₆₇₈₉".chars().enumerate() {
        t = t.replace(c, &k.to_string());
    }
    let i = t.find("un+1=")?;
    if i > 0 && t[..i].chars().next_back().is_some_and(char::is_alphabetic) {
        return None;
    }
    let rhs: String = t[i + 5..].chars().take_while(|c| !matches!(c, ',' | ';' | '.' | '?' | '؟' | '،') && !c.is_alphabetic() || matches!(c, 'u' | 'n' | 'e' | 'l' | 's' | 'q' | 'r' | 't')).collect();
    // Stop at the next word ("et", "calculer"): the formula is letters u, n and functions.
    let rhs = rhs.split(" et ").next()?.split_whitespace().next()?.trim_end_matches(['+', '-', '*', '/']).replace("un", "u");
    if !rhs.contains('u') || rhs.contains('n') {
        return None;
    }
    let u0 = t.match_indices("u0=").next().map(|(j, _)| {
        t[j + 3..].chars().enumerate().take_while(|(k, c)| c.is_ascii_digit() || (*k == 0 && *c == '-') || ((*c == ',' || *c == '.' || *c == '/') && t[j + 3..].chars().nth(k + 1).is_some_and(|d| d.is_ascii_digit()))).map(|(_, c)| if c == ',' { '.' } else { c }).collect::<String>()
    }).filter(|v| !v.is_empty() && v != "-")?;
    // The asked term: "u3" not followed by "=" (u0 is given).
    let asked = t.match_indices('u').filter_map(|(j, _)| {
        let d: String = t[j + 1..].chars().take_while(char::is_ascii_digit).collect();
        (!d.is_empty() && !t[j + 1 + d.len()..].starts_with('=') && (j == 0 || !t[..j].chars().next_back().is_some_and(char::is_alphabetic))).then_some(d)
    }).last();
    Some(match asked {
        Some(k) => format!("recur {rhs} ; {u0} ; {k}"),
        None => format!("recur {rhs} ; {u0}"),
    })
}

/// An explicit sequence as written: "un = 1/n", "u(n) = n/(n+1)", "u_n = 2n + 3", asked for
/// its direction ("croissante") or its limit.
fn explicit_sequence(q: &str) -> Option<String> {
    let mut t = q.to_lowercase().replace(['{', '}', '_'], "").replace('ₙ', "n").replace("u(n)", "un");
    for op in ["=", "+", "-", "*", "/", "(", ")", "^"] {
        while t.contains(&format!(" {op}")) || t.contains(&format!("{op} ")) {
            t = t.replace(&format!(" {op}"), op).replace(&format!("{op} "), op);
        }
    }
    let i = t.find("un=")?;
    if i > 0 && t[..i].chars().next_back().is_some_and(char::is_alphabetic) {
        return None;
    }
    let rhs: String = t[i + 3..].chars().take_while(|c| !c.is_whitespace() && !matches!(c, ',' | ';' | '?' | '؟' | '،')).collect();
    let rhs = rhs.trim_end_matches(['.', '+', '-', '*', '/']).to_string();
    if !rhs.contains('n') || rhs.contains('u') {
        return None;
    }
    let low = q.to_lowercase();
    // A term asked: "calculer u_10", "u(10)", "u₁₀".
    let sub = |c: char| "₀₁₂₃₄₅₆₇₈₉".chars().position(|d| d == c).map_or(c, |d| char::from(b'0' + d as u8));
    let tt: String = t.chars().map(sub).collect::<String>().replace("u(", "u");
    let term = tt.match_indices('u').find_map(|(p, _)| {
        if tt[..p].chars().next_back().is_some_and(char::is_alphabetic) {
            return None;
        }
        let d: String = tt[p + 1..].chars().take_while(char::is_ascii_digit).collect();
        let after = tt[p + 1 + d.len()..].trim_start_matches(')');
        (!d.is_empty() && !after.starts_with('=') && !after.starts_with(|c: char| c.is_alphabetic())).then_some(d)
    });
    if MONOTONE.iter().any(|w| low.contains(w)) {
        Some(format!("monotony {rhs}"))
    } else if let Some(k) = term {
        Some(format!("value {rhs} at {k}"))
    } else if ["limite", "limit", "نهاية", "converge", "تقارب"].iter().any(|w| low.contains(w)) {
        Some(format!("sequence {rhs}"))
    } else {
        None
    }
}

fn ask_inner(t: Option<&mut Tutor>, q: &str, l: Lang) -> (String, Result<Worked, mathe::MathError>) {
    let original = q;
    let prepared = prepare(q);
    let q = prepared.as_str();
    // Coin, die and urn exercises, read before dictation turns "3 fois" into "3 *".
    let fits = |call: &str| task_fits(call, original);
    if let Some(cmd) = probability_words(original) {
        if let Ok(w) = mathe::run(&cmd, l) {
            return (cmd, Ok(w));
        }
    }
    // Notations rules read better than the model: C(10,3), a sequence, an ODE with its
    // initial conditions.
    if let Some(cmd) = explicit_sequence(original).filter(|c| fits(c)) {
        if let Ok(w) = mathe::run(&cmd, l) {
            return (cmd, Ok(w));
        }
    }
    if let Some(cmd) = school_words(original).filter(|c| fits(c)) {
        if let Ok(w) = mathe::run(&cmd, l) {
            return (cmd, Ok(w));
        }
    }
    if let Some(cmd) = notation(q).filter(|c| fits(c)) {
        if let Ok(w) = mathe::run(&cmd, l) {
            return (cmd, Ok(w));
        }
    }
    if let Ok(w) = mathe::run(q, l) {
        return (q.to_string(), Ok(w));
    }
    // Physics and chemistry: data with units and a quantity to compute. The call names the
    // relation (`physex spring_T`), so follow-ups can vary it.
    if let Some((w, id)) = Some(q).filter(|q| !looks_like_math(q) && fits("phys")).and_then(|q| mathe::phys::answer_id(q, l)) {
        return (if id.is_empty() { "phys".to_string() } else { format!("physex {id}") }, Ok(w));
    }
    // Inheritance shares and Islamic measures (Lettres originales).
    if let Some((w, call)) = mathe::heritage::answer(q, l).or_else(|| mathe::measures::answer(q, l)) {
        return (call, Ok(w));
    }
    // Genotypes as written: dictation's lower-casing would turn X^A into x^a.
    if let Some(w) = mathe::genetics::answer(original, l).or_else(|| mathe::genetics::answer(q, l)) {
        let call = w.question.split_once(" : ").map_or("cross".to_string(), |(_, c)| format!("cross {}", c.replace('\u{2066}', "").replace('\u{2069}', "").replace(" × ", " x ")));
        return (call, Ok(w));
    }
    let Some(t) = t else { return (q.to_string(), mathe::run(q, l)) };
    let call = t.model.answer(&mut t.state, &t.router, q);
    // The model decides what to do; a formula written in the question is copied from it as
    // is (the small model can rewrite a long one: ln(x+4) → ln(x)).
    let call = verbatim(&call, q, l).unwrap_or(call);
    // "La suite uₙ = … est-elle croissante ?": its direction, not its limit.
    let low = original.to_lowercase();
    let sequence = ["suite", "sequence", "متتالية"].iter().any(|w| low.contains(w));
    // "Montrer que f est croissante": the study gives the direction (not the derivative alone).
    let call = match call.strip_prefix("derive ") {
        Some(f) if !sequence && MONOTONE.iter().any(|w| low.contains(w)) => format!("study {f}"),
        _ => call,
    };
    let call = match call.strip_prefix("sequence ").or_else(|| call.strip_prefix("study ").filter(|_| sequence)) {
        Some(u) if MONOTONE.iter().any(|w| low.contains(w)) => format!("monotony {}", if call.starts_with("study ") { u.replace('x', "n") } else { u.to_string() }),
        _ => call,
    };
    // A function of y alone ("tangent y^2") is a misreading, not an answer.
    if let Some((verb, f)) = call.split_once(' ') {
        let f = f.split(" at ").next().unwrap_or(f);
        let letters: Vec<char> = f.chars().filter(|c| c.is_ascii_alphabetic()).collect();
        if ["derive", "study", "tangent", "primitive", "limit"].contains(&verb) && !letters.contains(&'x') && letters.iter().any(|c| !"elnsqrtcoaip".contains(*c)) {
            return (call, Err(mathe::MathError::Unsupported));
        }
    }
    // Never answer an exercise the student did not ask: the formula must come from the text,
    // and the command must do the task the question names.
    if !faithful(&call, q) || !fits(&call) {
        return (call, Err(mathe::MathError::Unsupported));
    }
    let w = mathe::run(&call, l);
    (call, w)
}

/// Whether a phrase is in the text as whole words ("onde" is not in "seconde", "graph " has no
/// pH). A final '*' allows any ending ("radioacti*"); a plural s is always allowed.
fn has_word(t: &str, w: &str) -> bool {
    let (w, prefix) = w.strip_suffix('*').map_or((w, false), |w| (w, true));
    t.match_indices(w).any(|(i, _)| {
        let before = t[..i].chars().next_back();
        let rest = &t[i + w.len()..];
        let rest = if prefix { rest.trim_start_matches(char::is_alphabetic) } else { rest.strip_prefix(['s', 'x']).unwrap_or(rest) };
        // Arabic words take prefixes (ال، و، ب، ل) and suffixes: only the Latin ones need edges.
        let arabic = w.chars().any(|c| ('\u{600}'..='\u{6ff}').contains(&c));
        arabic || (!before.is_some_and(char::is_alphanumeric) && !rest.chars().next().is_some_and(char::is_alphanumeric))
    })
}

/// A physics or chemistry situation: a number with a physical unit ("20 m/s", "5 µF", "2 N"),
/// or a noun that only physics uses. "Vitesse", "solution" or "graph" alone are maths words too.
fn physics_situation(q: &str) -> bool {
    let t = q.to_lowercase();
    let nouns = [
        "pendule", "pendulum", "نواس", "ressort", "نابض", "demi-vie", "demi-vies", "half-life", "half-lives", "عمر النصف", "أعمار نصف", "اعمار نصف", "الأنوية", "radioacti*", "إشعاع", "condensateur", "capacitor", "مكثف",
        "photon", "فوتون", "satellite", "قمر اصطناعي", "onde", "longueur d'onde", "wave", "wavelength", "موجة", "chute libre", "free fall", "سقوط", "énergie cinétique",
        "kinetic energy", "طاقة الحركة", "force de laplace", "laplace force", "قوة لابلاس", "champ magnétique", "magnetic field", "مغناطيسي", "solution aqueuse",
        "aqueous solution", "محلول", "mol/l", "pka", "acide", "acid", "حمض", "soude", "hydroxyde", "électron", "electron", "إلكترون", "noyau*", "nucleus", "isotope*",
    ];
    if nouns.iter().any(|w| has_word(&t, w)) || q.split(|c: char| !c.is_alphanumeric()).any(|w| w == "pH") {
        return true;
    }
    // A number then a unit, the unit a whole word. Units that are also maths letters (N, V, A,
    // T, F, J, W, s, m, g, L) count only as written in physics: N, V, A… in capitals.
    let units_any = ["kg", "mg", "cm", "mm", "km", "ms", "min", "hz", "khz", "nm", "µm", "kj", "ev", "mev", "mv", "ma", "ω", "kω", "µf", "nf", "mf", "mt", "mol", "mol/l", "ml", "°c", "pa", "n/m", "m/s", "km/h", "m/s²", "m/s2", "ans", "jours", "années"];
    let units_exact = ["N", "V", "A", "T", "F", "J", "W", "K", "L", "s", "m", "g"];
    let c: Vec<char> = q.chars().collect();
    let mut i = 0;
    while i < c.len() {
        if !c[i].is_ascii_digit() {
            i += 1;
            continue;
        }
        while i < c.len() && (c[i].is_ascii_digit() || matches!(c[i], ',' | '.') && c.get(i + 1).is_some_and(char::is_ascii_digit)) {
            i += 1;
        }
        let tail: String = c[i..].iter().collect();
        let unit: String = tail.trim_start().chars().take_while(|c| !c.is_whitespace() && !matches!(c, ',' | ';' | '.' | ')' | '(' | '?' | '!' | '،' | '؟' | '=')).collect();
        let spaced = tail.starts_with(' ');
        let exact = units_exact.contains(&unit.as_str()) && (spaced || unit.chars().all(char::is_uppercase));
        if !unit.is_empty() && (exact || units_any.contains(&unit.to_lowercase().as_str())) {
            return true;
        }
    }
    false
}

/// Words asking whether a function or a sequence is increasing.
const MONOTONE: &[&str] = &["croissant", "décroissant", "monoton", "sens de variation", "increasing", "decreasing", "متزايد", "متناقص", "رتابة"];

/// Whether the command does the task the question names. A verified answer to another
/// task ("PGCD = 1" for a remainder, C(6, 6) for a probability, a derivative for the
/// asymptotes) is worse than no answer: when the question says what it wants, the verb must
/// be one that gives it.
pub fn task_fits(call: &str, q: &str) -> bool {
    let verb = call.split_whitespace().next().unwrap_or("");
    let t = q.to_lowercase();
    let has = |ks: &[&str]| ks.iter().any(|k| t.contains(k));
    let only = |vs: &[&str]| vs.contains(&verb);
    // A physics or chemistry situation is answered by a physics relation (or, in the
    // literary series, by a measure or an inheritance share), never by a maths command.
    let physics = physics_situation(q);
    if physics && !only(&["phys", "physex", "physquiz", "measure", "heritage", "cross"]) {
        return false;
    }
    // An inequality is solved, not read as a formula of kinematics.
    if (has(&["inéquation", "inequation", "inequality", "متراجحة"]) || q.replace("->", "").replace("=>", "").contains(['<', '>', '≤', '≥'])) && !only(&["solve", "solvec"]) {
        return false;
    }
    // A remainder of a division (not "ce qui reste" of a decay).
    if (has(&["division euclidienne", "remainder", "باقي القسمة", "باقي"]) || (t.contains("reste de") && t.contains(" par "))) && !only(&["powmod", "congr", "euclid"]) {
        return false;
    }
    if has(&["pgcd", "gcd", "القاسم المشترك", "قاسم مشترك"]) && !only(&["gcd", "bezout"]) {
        return false;
    }
    if has(&["proba", "probability", "احتمال"]) && !only(&["binom", "draw", "drawk", "bayes", "law", "fluct", "confidence", "cond", "condb", "varx"]) {
        return false;
    }
    // The converse: a counting, arithmetic or probability command needs its topic in the
    // question ("calculer AB" for A(1,2) and B(3,4) is not C(2, 1)).
    let topic: &[&str] = match verb {
        "comb" => &["combien", "nombre de", "how many", "combinaison", "combination", "parmi", "among", "out of", "choisir", "choose", "c(", "توفيق", "عدد", "كم", "من بين", "dénombr", "denombr", "count"],
        "gcd" | "bezout" => &["pgcd", "gcd", "diviseur", "divisor", "bezout", "bézout", "بيزو", "euclid", "إقليدس", "اقليدس", "أقليدس", "القاسم", "قاسم"],
        "powmod" | "congr" | "euclid" => &["reste", "modulo", "mod", "≡", "congru", "remainder", "باقي", "division", "قسمة", "["],
        "factor" => &["premier", "prime", "décompos", "decompos", "factor", "diviseur", "divisor", "قواسم", "قاسم", "أولي", "اولي", "تحليل"],
        "fact" => &["!", "factori", "عاملي"],
        "dioph" => &["diophant", "entier", "integer", "صحيح"],
        "binom" | "draw" | "drawk" | "bayes" | "cond" | "condb" | "law" | "fluct" | "confidence" | "varx" => &[
            "probab", "احتمال", "loi", "law", "espérance", "esperance", "expect", "variance", "e(x)", "fluctuation", "confiance", "confidence", "p(", "p =", "p=",
            "échantillon", "echantillon", "sample", "عينة", "fréquence", "frequence", "frequency", "تواتر", "hypoth", "فرضية", "ثقة", "intervalle", "interval",
            "تباين", "أمل", "قانون", "مجال", "binomial", "ثنائي",
        ],
        "regress" => &["ajustement", "régression", "regression", "nuage", "corrélation", "correlation", "انحدار", "تعديل"],
        "stats" => &["moyenne", "mean", "average", "variance", "écart", "ecart", "deviation", "وسط", "متوسط", "تباين", "انحراف"],
        _ => &[],
    };
    if !topic.is_empty() && !has(topic) {
        return false;
    }
    // A parametric curve has two coordinates written in the question, x(t) and y(t).
    if verb == "param" && !(has(&["y(t)", "y =", "y=", "paramétr", "parametr", "وسيط"]) && has(&["x(t)", "x =", "x="])) {
        return false;
    }
    // A sum asked ("somme des termes"): one term is not the answer.
    if verb == "progression" && has(&["somme", "sum", "مجموع"]) {
        return false;
    }
    // A sum of a constant ("sum 50 from 1 to 50" for 1 + 2 + … + 50) is a misreading.
    if verb == "sum" && !call.split(" from ").next().unwrap_or("")[3..].chars().any(char::is_alphabetic) {
        return false;
    }
    // Tasks no command does: differentiability, continuity, the direction of a sequence.
    if has(&["asymptot", "مقارب"]) && !only(&["asymptotes"]) {
        return false;
    }
    if has(&["dérivable", "differentiable", "قابلة للاشتقاق", "قابلية الاشتقاق", "continue en", "continuous at", "متصلة"]) {
        return false;
    }
    let sequence = has(&["suite", "sequence", "متتالية"]);
    if has(MONOTONE) && !only(if sequence { &["monotony"] } else { &["study"] }) {
        return false;
    }
    true
}

/// Whether the model's command is the student's exercise: its numbers and functions are in
/// the question, and an equation or function to study has the unknown.
fn faithful(call: &str, q: &str) -> bool {
    let Some((verb, rest)) = call.split_once(' ') else { return true };
    // Every number of the command is in the question (whatever the command): "C(7, 7)" for a
    // question without a 7 is an exercise the model made up. 0, 1 and 2 can be implicit
    // (x², a coin's 1/2, "au moins un").
    let sup = |s: &str| s.chars().map(|c| "⁰¹²³⁴⁵⁶⁷⁸⁹".chars().position(|d| d == c).map_or(c, |d| char::from(b'0' + d as u8))).collect::<String>();
    let digits = |s: &str| s.split(|c: char| !c.is_ascii_digit()).filter(|n| !n.is_empty()).map(|n| n.trim_start_matches('0').to_string()).collect::<Vec<_>>();
    // The question's numbers without "Exercice 2" or "Bac 2022"; 1 and 2 can be implicit
    // only in a formula (x², the 1/2 of a coin), not as the data of a count or a remainder.
    let mut qn = digits(&sup(q));
    for label in label_numbers(q) {
        if let Some(k) = qn.iter().position(|n| *n == label) {
            qn.remove(k);
        }
    }
    let formula_verb = ["solve", "solvec", "derive", "study", "primitive", "tangent", "limit", "integral", "area", "mean", "value", "ode", "sequence", "monotony", "recur", "binom", "complex", "sum"].contains(&verb);
    if !digits(&sup(rest)).iter().all(|n| n.is_empty() || qn.contains(n) || (formula_verb && (n == "1" || n == "2"))) {
        return false;
    }
    // A function of the question's formula must stay in the command: "∫ cos x dx" is not ∫ x dx.
    if formula_verb {
        // The question's formula, and the whole text for a function glued to a symbol ("∫ln x").
        let ql = q.to_lowercase();
        let glued = |f: &str| ql.match_indices(f).any(|(i, _)| {
            let before = ql[..i].chars().next_back();
            let after = ql[i + f.len()..].chars().next();
            !before.is_some_and(char::is_alphabetic) && after.is_none_or(|c| !c.is_alphabetic() || c == 'x')
        });
        if let Some(fq) = formula_in(q).map(|f| f.to_lowercase()).or(Some(String::new())) {
            for fun in ["ln", "cos", "sin", "tan", "e^", "exp", "sqrt", "√"] {
                let in_call = rest.contains(fun) || (fun == "√" && rest.contains("sqrt")) || (fun == "sqrt" && rest.contains('√')) || (fun == "exp" && rest.contains("e^")) || (fun == "e^" && rest.contains("exp"));
                if (fq.contains(fun) || (fun.len() > 1 && fun.chars().all(char::is_alphabetic) && glued(fun))) && !in_call {
                    return false;
                }
            }
        }
    }
    // Divisibility only when the question is about it: "u10 … raison 3 … 2" is not a gcd.
    if ["gcd", "bezout", "factor", "lcm", "dioph", "congr", "powmod"].contains(&verb) {
        let ql = q.to_lowercase();
        return [
            "pgcd", "ppcm", "gcd", "lcm", "bezout", "bézout", "diviseur", "divisor", "divisib", "premier", "prime", "facteur", "factor", "décompos", "decompos",
            "congru", "≡", "modulo", "mod ", "entier", "integer", "ℤ", "z²", "dioph", "reste", "remainder", "باقي", "بواقي", "puissance", "power", "قوة", "قاسم", "مضاعف", "أولي", "اولي", "تحليل", "يقسم", "موافق", "بيزو", "صحيحة",
        ]
        .iter()
        .any(|w| ql.contains(w));
    }
    if !["solve", "solvec", "derive", "study", "primitive", "tangent", "limit", "integral"].contains(&verb) {
        return true;
    }
    let ql = q.to_lowercase();
    let f = rest.split(" at ").next().unwrap_or(rest).split(" from ").next().unwrap_or(rest);
    // An equation, a function: the unknown is in it.
    // A constant is a function too ("la dérivée de 5", "primitive de 3"), when the question
    // writes that number; otherwise the unknown must be in it.
    let constant = matches!(verb, "derive" | "primitive") && f.trim().parse::<f64>().is_ok() && data_numbers(q).iter().any(|n| n == f.trim());
    if !f.contains(['x', 'z']) && !constant {
        return false;
    }
    if verb.starts_with("solve") && !f.contains(['=', '<', '>', '≤', '≥']) {
        return false;
    }
    // Functions the student did not write ("ln" from nowhere).
    for fun in ["ln", "e^", "sqrt", "sin", "cos", "tan"] {
        if f.contains(fun) && !ql.contains(fun) && !(fun == "sqrt" && (ql.contains('√') || ql.contains("racine") || ql.contains("جذر"))) && !(fun == "e^" && (ql.contains("exp") || ql.contains("أسي"))) {
            return false;
        }
    }
    // Numbers the student did not write.
    let nums = |s: &str| s.split(|c: char| !c.is_ascii_digit()).filter(|n| !n.is_empty()).map(str::to_string).collect::<Vec<_>>();
    let qn = nums(q);
    nums(rest).iter().all(|n| qn.contains(n) || n == "1" || n == "2" && (ql.contains('²') || ql.contains("carré") || ql.contains("تربيع") || ql.contains("squared")))
}

/// A maths question, not physics: "the tangent to y = x² at abscissa 2" has numbers and
/// letters, but no physical quantity to compute.
fn looks_like_math(q: &str) -> bool {
    let q = q.to_lowercase();
    [
        "tangent", "dérivée", "derivative", "dériver", "limite", "limit", "intégrale", "integral", "primitive", "étudier", "étude", "study", "abscisse", "abscissa", "f(x)", "g(x)", "ln(", "e^",
        // Geometry, probability, arithmetic, algebra: points like A(1, 2) are not amperes.
        "droite", "line through", "cartésienne", "cartesian", "plan passant", "plane through", "barycentre", "barycenter", "vecteur", "vector",
        "p(a)", "p(b", "proba", "binomial", "intervalle", "interval", "confiance", "confidence", "fluctuation", "premier", "prime", "pgcd", "gcd", "bezout", "bézout",
        "matrice", "matrix", "complexe", "complex", "suite", "sequence", "u(n", "système", "system",
        "مشتقة", "نهاية", "المماس", "ادرس", "دالة أصلية", "تكامل", "مستقيم", "احتمال", "مجال ثقة", "أولي", "مصفوفة", "متتالية", "مرجح", "شعاع",
    ]
        .iter()
        .any(|k| q.contains(k))
}

/// The student's text made easier to read: accents students skip, words for symbols.
pub fn prepare(q: &str) -> String {
    // Eastern Arabic digits (٢x + ٣ = ٧) and the Arabic decimal comma.
    let mut s: String = q
        .chars()
        .map(|c| match c {
            '٠'..='٩' => char::from(b'0' + (c as u32 - '٠' as u32) as u8),
            '۰'..='۹' => char::from(b'0' + (c as u32 - '۰' as u32) as u8),
            '٫' => ',',
            _ => c,
        })
        .collect();
    // LaTeX-style exponents: e^{-x} → e^(-x).
    while let Some(i) = s.find("^{") {
        let Some(j) = s[i..].find('}').map(|j| i + j) else { break };
        s = format!("{}^({}){}", &s[..i], &s[i + 2..j], &s[j + 1..]);
    }
    // A remark in brackets, "(détailler les étapes)", "(please)": words, no math.
    let mut from = 0;
    while let Some(i) = s[from..].find('(').map(|i| from + i) {
        let Some(j) = s[i..].find(')').map(|j| i + j) else { break };
        let inner = &s[i + 1..j];
        let words = inner.split_whitespace().filter(|w| w.chars().count() > 3 && w.chars().all(char::is_alphabetic)).count();
        if words >= 2 && inner.chars().all(|c| c.is_alphabetic() || c.is_whitespace() || "'’,.!".contains(c)) {
            s.replace_range(i..=j, "");
        } else {
            from = j;
        }
    }
    // Dictation writes the unknown as "X", "اكس" or "س", and operations as words.
    s = s.replace('X', "x").replace('×', "*").replace('−', "-");
    for (a, b) in [
        ("إكس", "x"), ("اكس", "x"), ("أكس", "x"), (" زائد ", " + "), (" ناقص ", " - "), (" يساوي ", " = "), (" ضرب ", " * "), (" تربيع", "^2"), (" مربع", "^2"),
        (" plus ", " + "), (" moins ", " - "), (" égale ", " = "), (" égal ", " = "), (" egale ", " = "), (" fois ", " * "), (" au carré", "^2"),
        (" equals ", " = "), (" minus ", " - "), (" times ", " * "), (" squared", "^2"),
    ] {
        s = s.replace(a, b);
    }
    // The Arabic letter س is the unknown x when it stands next to math (2س + 3 = 7, س² ),
    // not inside an Arabic word.
    let cs: Vec<char> = s.chars().collect();
    let arabic = |c: Option<&char>| c.is_some_and(|c| ('\u{0621}'..='\u{064A}').contains(c));
    s = cs.iter().enumerate().map(|(i, c)| if *c == 'س' && !arabic(i.checked_sub(1).and_then(|k| cs.get(k))) && !arabic(cs.get(i + 1)) { 'x' } else { *c }).collect();
    // "2 x" → "2x"
    let chars: Vec<char> = s.chars().collect();
    let mut joined = String::with_capacity(s.len());
    for (i, c) in chars.iter().enumerate() {
        if *c == ' ' && i > 0 && chars[i - 1].is_ascii_digit() && chars.get(i + 1) == Some(&'x') && chars.get(i + 2).is_none_or(|n| !n.is_alphabetic()) {
            continue;
        }
        joined.push(*c);
    }
    s = joined;
    // Unaccented keywords ("etude de f", "resoudre"), longest first.
    for (a, b) in [
        // Not "equation": English writes it that way.
        ("differentielle", "différentielle"), ("etudier", "étudier"), ("etude", "étude"),
        ("derivee", "dérivée"), ("deriver", "dériver"), ("resoudre", "résoudre"), ("integrale", "intégrale"), ("algebrique", "algébrique"),
    ] {
        for (from, to) in [(a.to_string(), b.to_string()), (capital(a), capital(b))] {
            s = s.replace(&from, &to);
        }
    }
    // "racine de x", "racine carrée de x+1", "racine(3)" → √
    for w in ["racine carrée de ", "racine carree de ", "racine de ", "la racine de "] {
        while let Some(i) = s.find(w) {
            let rest = &s[i + w.len()..];
            let arg: String = rest.split_whitespace().next().unwrap_or("").trim_end_matches([',', '.', '?']).to_string();
            let tail = &rest[rest.find(&arg).map_or(0, |k| k + arg.len())..];
            s = format!("{}sqrt({arg}){tail}", &s[..i]);
        }
    }
    s = s.replace("racine(", "sqrt(");
    // "lim x->0 de f" / "lim x→0 f" → "limite de f en 0"
    if let Some(i) = s.find("x->").or_else(|| s.find("x→")).or_else(|| s.find("x ->")) {
        let after = &s[i..];
        let arrow = after.find('>').map(|k| k + 1).or_else(|| after.find('→').map(|k| k + '→'.len_utf8())).unwrap_or(0);
        let rest = after[arrow..].trim_start();
        let point: String = rest.split_whitespace().next().unwrap_or("").to_string();
        let expr = rest[point.len()..].trim_start().trim_start_matches("de ").trim();
        if !point.is_empty() && !expr.is_empty() {
            // Keep what comes before "lim": "Soit f(x) = ln(x)/x, calculer lim x->+inf de f(x)".
            let head = s[..i].trim_end();
            let head = head.strip_suffix("lim").or_else(|| head.strip_suffix("limite")).unwrap_or(head).trim_end();
            let head = head.trim_end_matches(|c: char| c.is_alphabetic() || c == '\'' || c == ' ').trim_end();
            s = if head.is_empty() { format!("limite de {expr} en {point}") } else { format!("{head} limite de {expr} en {point}") };
        }
    }
    // A decimal comma inside a coefficient: "1,05x = 210" is 1.05x (not the list "1, 05").
    // Coordinates "A(1,2)" are left alone: a letter or "(" must follow the decimals.
    let c: Vec<char> = s.chars().collect();
    let mut out = String::with_capacity(s.len());
    for (k, &ch) in c.iter().enumerate() {
        let dec = ch == ',' && k > 0 && c[k - 1].is_ascii_digit() && c.get(k + 1).is_some_and(char::is_ascii_digit) && {
            let end = (k + 1..c.len()).find(|&j| !c[j].is_ascii_digit()).unwrap_or(c.len());
            c.get(end).is_some_and(|n| n.is_ascii_lowercase() || *n == '(')
        };
        out.push(if dec { '.' } else { ch });
    }
    s = out;
    s
}

fn capital(w: &str) -> String {
    let mut c = w.chars();
    c.next().map(|f| f.to_uppercase().collect::<String>() + c.as_str()).unwrap_or_default()
}

/// Commands read from a notation: `C(10,3)`, `u(n+1) = 0.5u(n) + 3, u0 = 2`,
/// `y' + y = 0 avec y(0) = 2`.
/// "suite arithmétique de raison 3, u0 = 2, calculer u10", "متتالية حسابية أساسها 3 وحدها الأول 2":
/// the asked term of an arithmetic or geometric sequence.
fn progression(q: &str) -> Option<String> {
    let mut t = q.to_lowercase().replace(['_', '(', ')'], "");
    for (k, c) in "₀₁₂₃₄₅₆₇₈₉".chars().enumerate() {
        t = t.replace(c, &k.to_string());
    }
    let kind = if ["arithm", "حسابية", "حسابيه"].iter().any(|w| t.contains(w)) {
        "a"
    } else if ["géométrique", "geometrique", "geometric", "هندسية", "هندسيه"].iter().any(|w| t.contains(w)) {
        "g"
    } else {
        return None;
    };
    // The number shortly after a word: "raison r = 3", "أساسها 3", "u0 = 2".
    let after = |w: &str| -> Option<String> {
        let i = t.find(w)? + w.len();
        let rest: String = t[i..].chars().skip_while(|c| !c.is_ascii_digit() && *c != '-').take(16).collect();
        let n: String = rest.chars().enumerate().take_while(|(k, c)| c.is_ascii_digit() || (*k == 0 && *c == '-') || ((*c == ',' || *c == '/' || *c == '.') && rest[..].chars().nth(k + 1).is_some_and(|d| d.is_ascii_digit()))).map(|(_, c)| c).collect();
        let gap = t[i..].find(&n)?;
        (!n.is_empty() && n != "-" && t[i..i + gap].chars().count() <= 6).then_some(n)
    };
    let ratio = ["raison", "أساسها", "اساسها", "أساس", "common difference", "ratio"].iter().find_map(|w| after(w))?;
    // A given term is "u0 = 2" ("u10" is the asked one, not u1).
    let given = |w: &str| -> Option<String> {
        let i = t.match_indices(w).map(|(i, _)| i + w.len()).find(|&i| t[i..].trim_start().starts_with('='))?;
        let v = t[i..].trim_start()[1..].trim_start();
        let n: String = v.chars().enumerate().take_while(|(k, c)| c.is_ascii_digit() || (*k == 0 && *c == '-') || matches!(c, ',' | '/' | '.')).map(|(_, c)| c).collect();
        let n = n.trim_end_matches([',', '/', '.']).to_string();
        (!n.is_empty() && n != "-").then_some(n)
    };
    let (p, first) = if let Some(v) = given("u0") {
        (0, v)
    } else if let Some(v) = given("u1") {
        (1, v)
    } else {
        (0, ["premier terme", "حدها الأول", "حدها الاول", "first term"].iter().find_map(|w| after(w))?)
    };
    // The asked term: u10, not followed by "=".
    let b = t.as_bytes();
    let mut k = None;
    for (i, _) in t.match_indices('u') {
        let d: String = t[i + 1..].chars().take_while(char::is_ascii_digit).collect();
        let next = t[i + 1 + d.len()..].trim_start();
        if !d.is_empty() && !next.starts_with('=') && (i == 0 || !b[i - 1].is_ascii_alphabetic()) {
            k = Some(d);
        }
    }
    // "le cinquième terme", "الحد الخامس", "the fifth term": counted from the first term.
    let ordinals: [(&[&str], usize); 9] = [
        (&["deuxième", "second", "الثاني"], 2), (&["troisième", "third", "الثالث"], 3), (&["quatrième", "fourth", "الرابع"], 4),
        (&["cinquième", "fifth", "الخامس"], 5), (&["sixième", "sixth", "السادس"], 6), (&["septième", "seventh", "السابع"], 7),
        (&["huitième", "eighth", "الثامن"], 8), (&["neuvième", "ninth", "التاسع"], 9), (&["dixième", "tenth", "العاشر"], 10),
    ];
    let k = k.or_else(|| {
        let num = t.split_whitespace().zip(t.split_whitespace().skip(1)).find_map(|(a, b)| {
            let d: String = a.chars().take_while(char::is_ascii_digit).collect();
            let suffix = &a[d.len()..];
            (["terme", "term", "termes"].contains(&b) && !d.is_empty() && ["th", "st", "nd", "rd", "e", "ème", "ieme", "ième"].contains(&suffix)).then(|| d.parse::<usize>().ok()).flatten()
        });
        if let Some(o) = num.filter(|o| *o >= 1) {
            return Some((p + o - 1).to_string());
        }
        let ord = ordinals.iter().find(|(ws, _)| ws.iter().any(|w| ["terme", "term", "الحد"].iter().any(|h| t.contains(&format!("{w} {h}")) || t.contains(&format!("{h} {w}")))))?.1;
        Some((p + ord - 1).to_string())
    });
    // "La somme u0 + u1 + … + u10", "la somme des 10 premiers termes": a sum, not one term.
    if ["somme", "sum", "مجموع"].iter().any(|w| t.contains(w)) {
        let count = ["premiers termes", "first terms", "حدود الأولى", "حدود الاولى", "الحدود الأولى"].iter().find_map(|w| {
            let i = t.find(w)?;
            t[..i].split_whitespace().last().and_then(|n| n.parse::<usize>().ok())
        });
        let last = match count {
            Some(n) if n >= 1 => p + n - 1,
            _ => k?.parse().ok()?,
        };
        let term = if kind == "a" { format!("{first} + {ratio}*(k - {p})") } else { format!("({first})*({ratio})^(k - {p})") };
        return Some(format!("sum {} from {p} to {last}", term.replace(',', ".")));
    }
    Some(format!("progression {kind} {first} {p} {ratio} {}", k?))
}

/// "∫₀¹ x e^x dx", "∫_0^1 …", "intégrale de 0 à 1 de …": the bounds and the integrand.
fn integral_bounds(q: &str) -> Option<String> {
    let i = q.find('∫')?;
    let r = &q[i + '∫'.len_utf8()..];
    let sub = |c: char| "₀₁₂₃₄₅₆₇₈₉".chars().position(|d| d == c);
    let sup = |c: char| "⁰¹²³⁴⁵⁶⁷⁸⁹".chars().position(|d| d == c);
    let mut cs = r.chars().peekable();
    let (mut lo, mut hi) = (String::new(), String::new());
    while let Some(&c) = cs.peek() {
        if let Some(d) = sub(c) {
            lo.push(char::from(b'0' + d as u8));
        } else if let Some(d) = sup(c) {
            hi.push(char::from(b'0' + d as u8));
        } else {
            break;
        }
        cs.next();
    }
    let mut rest: String = cs.collect();
    // ∫_0^1 or ∫_{0}^{1}
    if lo.is_empty() && rest.starts_with('_') {
        // A bound: a number, e or π ("∫_0^e", "∫_{0}^{1}").
        let bound = |t: &str| -> String {
            if t.starts_with('e') || t.starts_with('π') {
                return t.chars().take(1).collect();
            }
            if t.starts_with("pi") {
                return "pi".into();
            }
            t.chars().enumerate().take_while(|(k, c)| c.is_ascii_digit() || (*k == 0 && *c == '-') || ((*c == '.' || *c == ',') && *k > 0)).map(|(_, c)| c).collect()
        };
        let t = rest[1..].trim_start_matches(['(', '{']);
        let a = bound(t);
        let t = t[a.len()..].trim_start_matches([')', '}']);
        let t = t.strip_prefix('^')?.trim_start_matches(['(', '{']);
        let b = bound(t);
        rest = t[b.len()..].trim_start_matches([')', '}']).to_string();
        lo = a;
        hi = b;
    }
    if lo.is_empty() || hi.is_empty() {
        return None;
    }
    let f = rest.split("dx").next()?.trim().trim_start_matches(['(', ' ']).to_string();
    let f = if rest.trim_start().starts_with('(') && f.ends_with(')') && f.matches('(').count() < f.matches(')').count() { f[..f.len() - 1].to_string() } else { f };
    (!f.is_empty() && f.contains('x')).then(|| format!("integral {} from {lo} to {hi}", f.trim()))
}

/// An integral in words: "integral of cos(x) from 0 to pi/2", "intégrale de 1 à e de 1/x dx",
/// "intégrale de x² entre 0 et 1", "احسب التكامل من 0 إلى 2 للدالة 2x". The bounds are read as
/// written, so a model cannot turn π/2 into π.
fn integral_words(q: &str) -> Option<String> {
    let low = q.to_lowercase().replace('’', "'");
    let at = ["integral", "intégrale", "integrale", "تكامل"].iter().filter_map(|k| low.find(k).map(|p| p + k.len())).min()?;
    let r = &low[at..];
    // A bound: -1, 2,5, e, pi, π, pi/2, 3π/4.
    let bound = |t: &str| -> Option<(String, usize)> {
        let t0 = t.trim_start();
        let skip = t.len() - t0.len();
        // ln(2), ln 2, ln2
        if let Some(l) = t0.strip_prefix("ln") {
            let inner = l.trim_start_matches([' ', '(']);
            let d: String = inner.chars().take_while(|c| c.is_ascii_digit()).collect();
            let close = usize::from(l.trim_start().starts_with('(') && inner[d.len()..].starts_with(')'));
            if !d.is_empty() && (close == 1 || !l.trim_start().starts_with('(')) {
                return Some((format!("ln({d})"), skip + 2 + (l.len() - inner.len()) + d.len() + close));
            }
        }
        let tok: String = t0.chars().take_while(|c| c.is_ascii_digit() || "-.,/πpie".contains(*c)).collect();
        let tok = tok.trim_end_matches([',', '.', '/']).to_string();
        let core = tok.trim_start_matches('-');
        let ok = !core.is_empty()
            && core.split('/').count() <= 2
            && core.split('/').enumerate().all(|(k, part)| {
                let p = part.trim_start_matches(|c: char| c.is_ascii_digit() || c == '.' || c == ',');
                let digits = part.len() > p.len();
                (k > 0 && digits && p.is_empty()) || (k == 0 && (p.is_empty() && digits || ["e", "pi", "π"].contains(&p)))
            });
        // "e" alone must be the constant, not the start of a word ("et", "en").
        let next = t0[tok.len()..].chars().next();
        (ok && next.is_none_or(|c| !c.is_alphabetic())).then(|| (tok.replace(',', ".").replace("pi", "π"), skip + tok.len()))
    };
    // The bounds: "from A to B", "de A à B", "entre A et B", "من A إلى B".
    let mut bounds = None;
    for (open, mid) in [("from ", " to "), ("de ", " à "), ("de ", " a "), ("entre ", " et "), ("between ", " and "), ("من ", " إلى "), ("من ", " الى ")] {
        for (p, _) in r.match_indices(open) {
            let Some((a, n)) = bound(&r[p + open.len()..]) else { continue };
            let after = &r[p + open.len() + n..];
            let Some(after) = after.strip_prefix(mid).or_else(|| after.trim_start().strip_prefix(mid.trim_start())) else { continue };
            let Some((b, m)) = bound(after) else { continue };
            let end = r.len() - after.len() + m;
            bounds = Some((a, b, p, end));
            break;
        }
        if bounds.is_some() {
            break;
        }
    }
    let (a, b, p, end) = bounds?;
    // The integrand: the formula left once the bounds are taken out.
    let rest = format!("{} {}", &r[..p], &r[end..]);
    let rest = rest.replace(" dx", " ").replace("dx", " ");
    // A one-term integrand has no operator for formula_in: "للدالة 2x", "of 3x", "cos x".
    // Function names stay with their argument: "cos x" is not x.
    let f = formula_in(&rest).or_else(|| {
        let term = |w: &str| w.contains('x') && w.chars().all(|c| c.is_ascii_digit() || "x²³^.".contains(c));
        let fun = |w: &str| ["cos", "sin", "tan", "ln", "log", "exp", "sqrt", "√"].contains(&w);
        let ws: Vec<&str> = rest.split_whitespace().map(|w| w.trim_end_matches(['.', ',', '?', '؟', '،'])).collect();
        let mut best: Option<String> = None;
        let mut i = 0;
        while i < ws.len() {
            let mut j = i;
            while j < ws.len() && (fun(ws[j]) || term(ws[j])) {
                j += 1;
            }
            // A run ends on its variable: "cos x", "3x", not a bare "cos".
            if j > i && term(ws[j - 1]) {
                best = Some(ws[i..j].join(" "));
            }
            i = j.max(i + 1);
        }
        best
    })?;
    let f = f.trim().trim_start_matches("de ").trim_start_matches("of ").trim().to_string();
    (f.contains('x') && !f.contains('=')).then(|| format!("integral {f} from {a} to {b}"))
}

/// The function defined in the question: "f(x) = x² + 1" → "x² + 1".
fn defined_function(q: &str) -> Option<String> {
    let f = formula_in(q)?;
    let (lhs, rhs) = f.split_once('=')?;
    let lhs = lhs.trim();
    (lhs.len() <= 5 && lhs.ends_with("(x)")).then(|| rhs.trim().trim_end_matches(['.', ',', ';']).to_string()).filter(|r| r.contains('x'))
}

/// Two bounds after "entre", "de … à", "between", "بين": "entre 0 et 3" → ("0", "3").
fn bounds(q: &str) -> Option<(String, String)> {
    let low = q.to_lowercase();
    for (a, b) in [("entre ", " et "), ("between ", " and "), ("بين ", " و"), ("de ", " à "), ("from ", " to "), ("من ", " إلى ")] {
        for (i, _) in low.match_indices(a) {
            let rest = &low[i + a.len()..];
            let Some(j) = rest.find(b) else { continue };
            let x = rest[..j].trim().trim_start_matches("x = ").trim_start_matches("x=");
            let y: String = rest[j + b.len()..].trim_start().chars().take_while(|c| c.is_ascii_digit() || matches!(c, '-' | '+' | '.' | ',' | '/') || c.is_ascii_alphabetic()).collect();
            let num = |s: &str| !s.is_empty() && s.len() <= 6 && (s.parse::<f64>().is_ok() || s.replace(',', ".").parse::<f64>().is_ok() || ["e", "pi", "π", "1/2"].contains(&s));
            if num(x) && num(y.trim_end_matches(['.', ','])) {
                return Some((x.replace(',', "."), y.trim_end_matches(['.', ',']).replace(',', ".")));
            }
        }
    }
    None
}

/// Equations in x, y (and z) separated by ";", "," or "et": a linear system.
fn system_in(q: &str) -> Option<String> {
    let t = q.replace(" et ", " ; ").replace(" and ", " ; ").replace(" و ", " ; ").replace(',', " ; ");
    let eqs: Vec<String> = t.split(';').filter_map(|seg| formula_with(seg, &['='])).filter(|e| e.contains('x') && e.contains('y') && e.matches('=').count() == 1).collect();
    (eqs.len() >= 2 && eqs.len() <= 3).then(|| format!("system {}", eqs.join(" ; ")))
}

/// Number words and digits: "deux" → 2, "3" → 3.
fn small_number(w: &str) -> Option<i64> {
    let w = w.trim_matches(|c: char| !c.is_alphanumeric());
    if let Ok(n) = w.parse() {
        return Some(n);
    }
    let words = [
        ["zéro", "zero", "صفر"], ["un", "one", "واحد"], ["deux", "two", "اثنين"], ["trois", "three", "ثلاث"], ["quatre", "four", "أربع"],
        ["cinq", "five", "خمس"], ["six", "six", "ست"], ["sept", "seven", "سبع"], ["huit", "eight", "ثمان"], ["neuf", "nine", "تسع"], ["dix", "ten", "عشر"],
    ];
    let w = w.to_lowercase();
    // Arabic duals: "مرتين" (twice), "كرتين" (two balls).
    if ["مرتين", "مرتان", "كرتين", "كرتان", "اثنتين", "اثنان"].contains(&w.as_str()) {
        return Some(2);
    }
    words.iter().position(|ws| ws.iter().any(|x| w == *x || (x.chars().count() > 2 && w.starts_with(x) && w.chars().count() <= x.chars().count() + 2))).map(|n| n as i64)
        .or_else(|| (w == "une").then_some(1))
}

/// Coin, die and urn exercises written in words: "on lance 3 fois une pièce, probabilité
/// d'obtenir exactement 2 piles", "une urne contient 3 boules rouges et 5 noires, on tire 2
/// boules simultanément, probabilité d'avoir 2 rouges".
fn probability_words(q: &str) -> Option<String> {
    // "في آن واحد" (at once) has the word one in it: not a count.
    let low = q.to_lowercase().replace(['\'', ',', '.', ';', ':', '?', '؟', '،'], " ").replace("آن واحد", "معا").replace("ان واحد", "معا");
    let w: Vec<&str> = low.split_whitespace().collect();
    let has = |ks: &[&str]| ks.iter().any(|k| low.contains(k));
    // "n fois", "n times", "n مرات"
    let times = || w.windows(2).find_map(|p| ["fois", "times", "مرات", "مرة"].contains(&p[1]).then(|| small_number(p[0])).flatten());
    // "exactement k", "exactly k", "k piles"
    let exactly = |after: &[&str]| -> Option<i64> {
        w.windows(2).find_map(|p| ["exactement", "exactly"].contains(&p[0]).then(|| small_number(p[1])).flatten())
        // Arabic puts it after: "مرتين بالضبط".
        .or_else(|| w.windows(2).find_map(|p| (p[1] == "بالضبط").then(|| small_number(p[0])).flatten()))
        // Arabic duals of the faces: "وجهين" (two heads), "ظهرين".
        .or_else(|| w.iter().any(|t| ["وجهين", "وجهان", "ظهرين", "ظهران"].contains(t)).then_some(2))
        .or_else(|| {
            w.windows(2).find_map(|p| after.iter().any(|a| p[1].starts_with(a)).then(|| small_number(p[0])).flatten())
        })
    };
    // A biased coin or die ("truquée", "p = 0,6", "60 %") is not the fair case the commands assume.
    let biased = has(&["truqu", "pipé", "pipe ", "biais", "biased", "unfair", "loaded", "مغشوش", "غير متوازن", "غير متزن", "%"])
        || q.as_bytes().windows(3).any(|b| b[0].is_ascii_digit() && matches!(b[1], b'.' | b',' | b'/') && b[2].is_ascii_digit());
    // The asked event: the text after "probabilité"/"احتمال".
    let asked = ["proba", "probability", "احتمال"].iter().find_map(|k| low.find(k)).map(|i| &low[i..]).unwrap_or("");
    // "Au moins 1", "au plus 2": a sum of cases these commands do not give (P(X = k) only).
    let event = if asked.is_empty() { low.as_str() } else { asked };
    if ["au moins", "au plus", "at least", "at most", "على الأقل", "على الاقل", "على الأكثر", "على الاكثر", "moins de", "plus de", "more than", "less than"].iter().any(|b| event.contains(b)) {
        return None;
    }
    if has(&["pièce", "piece", "coin", "قطعة نقدية"]) {
        if biased {
            return None;
        }
        let n = times()?;
        let k = exactly(&["pile", "face", "head", "tail", "وجه", "ظهر"])?;
        return (k <= n).then(|| format!("binom {n} 1/2 {k}"));
    }
    let once = has(&["une fois", "une seule fois", "once", "مرة واحدة"]);
    if has(&[" dé", " de à", "un dé", "die ", "a die", "نرد", "زهر"]) && (times().is_some() || once) {
        // One face asked ("le 6", "الرقم 3"): binom n 1/6 k. An even number, "au moins 5"... is
        // another event.
        let at: Vec<&str> = asked.split_whitespace().map(|t| t.trim_matches(|c: char| !c.is_alphanumeric())).collect();
        let face = at.iter().any(|t| ["six", "ستة", "الستة", "السداسي"].contains(t))
            || at.windows(2).any(|p| ["le", "la", "face", "numéro", "numero", "chiffre", "obtenir", "على", "الرقم", "العدد", "الوجه", "number", "the", "a", "get", "getting"].contains(&p[0]) && ["1", "2", "3", "4", "5", "6"].contains(&p[1]));
        let other = ["pair", "impair", "even", "odd", "multiple", "premier", "prime", "inférieur", "supérieur", "moins", "plus", "less", "more", "least", "زوجي", "فردي", "أقل", "أكبر"];
        if biased || !face || other.iter().any(|o| asked.contains(o)) {
            return None;
        }
        if once && times().is_none() {
            return Some("binom 1 1/6 1".into());
        }
        let n = times()?;
        // "k fois le 6": the second "fois" count; or "exactement k".
        let ks: Vec<i64> = w.windows(2).filter_map(|p| ["fois", "times", "مرات", "مرة"].contains(&p[1]).then(|| small_number(p[0])).flatten()).collect();
        let k = ks.get(1).copied().or_else(|| exactly(&["six", "6", "1", "2", "3", "4", "5"]))?;
        return (k <= n).then(|| format!("binom {n} 1/6 {k}"));
    }
    // Drawn with replacement: independent draws, a binomial law; without replacement or at
    // once: counting (the same probability for "k good among n drawn").
    let replace = has(&["avec remise", "with replacement", "مع الإرجاع", "مع الارجاع", "بالإرجاع", "بالارجاع"]);
    let at_once = has(&["simultan", "en même temps", "at once", "at the same time", "آن واحد", "معا", "sans remise", "without replacement", "دون إرجاع", "دون ارجاع", "بدون إرجاع", "بدون ارجاع"]);
    if has(&["urne", "urn", "sac", "boîte", "boite", "box", "bag", "كيس", "صندوق"]) && (at_once || replace) && !(at_once && replace) {
        // Colours: "3 boules rouges", "5 noires", "كرات حمراء 3"… (number before the colour).
        // Whole words only: "vert" must not match "ouvert", "red" not "hundred", "صفر" (zero) not yellow.
        let colours = ["rouge", "noir", "blanc", "vert", "bleu", "jaune", "red", "black", "white", "green", "blue", "yellow", "حمر", "سود", "بيض", "خضر", "زرق", "صفر"];
        let colour_of = |t: &str| {
            let t = t.trim_matches(|c: char| !c.is_alphanumeric());
            let t = t.strip_prefix("ال").unwrap_or(t);
            colours.iter().find(|c| {
                t.strip_prefix(**c).is_some_and(|rest| {
                    // Arabic: حمراء, dual حمراوين / حمراوان, plural حمر.
                    if c.is_ascii() { ["", "s", "e", "es", "he", "hes"].contains(&rest) } else { ["اء", "اوين", "اوان"].contains(&rest) || (rest.is_empty() && **c != "صفر") }
                })
            }).copied()
        };
        let mut counts: Vec<(&str, i64)> = Vec::new();
        for (i, t) in w.iter().enumerate() {
            let Some(c) = colour_of(t) else { continue };
            // the number just before (skipping "boules", "balls", "كرات")
            let before = w[..i].iter().rev().take(2).find_map(|x| small_number(x));
            if let Some(n) = before {
                if !counts.iter().any(|(k, _)| *k == c) {
                    counts.push((c, n));
                }
            }
        }
        if counts.len() < 2 {
            return None;
        }
        // Drawn: the number after "tire"/"draw"/"نسحب".
        // "on tire 2 boules", "on tire successivement avec remise 2 boules".
        // Or before it: "two balls are drawn", "deux boules sont tirées".
        let drawn = w.iter().enumerate().find_map(|(i, t)| {
            ["tire", "tirer", "draw", "draws", "نسحب", "سحب"].iter().any(|k| t.starts_with(k))
                .then(|| w[i + 1..].iter().take(4).find_map(|x| small_number(x)).or_else(|| w[..i].iter().rev().take(3).find_map(|x| small_number(x))))
                .flatten()
        })?;
        // Asked: "k rouges" after "proba"/"احتمال".
        let from = low.find("proba").or_else(|| low.find("احتمال")).or_else(|| low.find("probability"))?;
        let ask: Vec<&str> = low[from..].split_whitespace().collect();
        // Every "k colour" of the asked event: "1 rouge et 1 verte" is a composition, not
        // "1 rouge" (the other colours do not count together then).
        let mut wanted: Vec<(&str, i64)> = Vec::new();
        for i in 0..ask.len() {
            let Some(c) = colour_of(ask[i]) else { continue };
            // "both are red", "toutes rouges": every ball drawn.
            let all = (1..=2).filter_map(|d| i.checked_sub(d)).any(|j| ["both", "all", "tous", "toutes", "كلاهما", "كلتاهما", "جميعها"].contains(&ask[j]));
            let k = (1..=2).filter_map(|d| i.checked_sub(d)).find_map(|j| small_number(ask[j])).or(all.then_some(drawn));
            if let Some(k) = k.filter(|_| !wanted.iter().any(|(x, _)| *x == c)) {
                wanted.push((c, k));
            }
        }
        if wanted.len() >= 2 {
            let ks: Vec<i64> = counts.iter().map(|(c, _)| wanted.iter().find(|(x, _)| x == c).map_or(0, |w| w.1)).collect();
            let all_known = wanted.iter().all(|(c, _)| counts.iter().any(|(x, _)| x == c));
            if replace || !all_known || ks.iter().sum::<i64>() != drawn {
                return None;
            }
            let ns: Vec<String> = counts.iter().map(|(_, n)| n.to_string()).collect();
            let ks: Vec<String> = ks.iter().map(i64::to_string).collect();
            return Some(format!("drawk {} ; {}", ns.join(" "), ks.join(" ")));
        }
        let (good, k) = *wanted.first()?;
        let g = counts.iter().find(|(c, _)| *c == good)?.1;
        // Several other colours count together as "not good".
        let other: i64 = counts.iter().filter(|(c, _)| *c != good).map(|(_, n)| n).sum();
        if replace {
            return (k <= drawn).then(|| format!("binom {drawn} {g}/{} {k}", g + other));
        }
        return Some(format!("draw {g} {other} {drawn} {k}"));
    }
    None
}

pub fn notation(q: &str) -> Option<String> {
    if let Some(c) = progression(q) {
        return Some(c);
    }

    let low = q.to_lowercase();
    if let Some(c) = integral_bounds(q).or_else(|| integral_words(q)) {
        return Some(c);
    }
    // A complex number and what to say about it: "module de z = -3 + 4i", "forme exponentielle".
    if ["module", "modulus", "argument", "forme algébrique", "forme algebrique", "forme exponentielle", "forme trigonométrique", "forme trigonometrique", "conjugué", "conjugue", "conjugate",
        "algebraic form", "exponential form", "trigonometric form", "معيار", "طويلة", "عمدة", "الشكل الجبري", "الشكل الأسي", "الشكل المثلثي", "مرافق"]
        .iter()
        .any(|w| low.contains(w))
    {
        if let Some(f) = formula_with(q, &['i']) {
            let f = f.rsplit('=').next().unwrap_or(&f).trim().to_string();
            if !f.contains('x') && !f.contains('z') && mathe::run(&format!("complex {f}"), Lang::Fr).is_ok() {
                return Some(format!("complex {f}"));
            }
        }
    }
    if let Some(c) = system_in(q) {
        return Some(c);
    }
    // "f(x) = x² + 1, calculer f(3)": a value, not a derivative.
    if let Some(f) = defined_function(q).or_else(|| formula_in(q).filter(|f| !f.contains('=') && f.contains('x'))) {
        if ["asymptot", "مقارب", "مقاربات"].iter().any(|w| low.contains(w)) {
            return Some(format!("asymptotes {f}"));
        }
    }
    if let Some(f) = defined_function(q) {
        // "f(x) = …, calculer f'(4)": the derivative (ask then adds its value at 4).
        if derivative_point(q).is_some() {
            return Some(format!("derive {f}"));
        }
        // The function's own name: "g(x) = x^2 + 1, calculer g(3)".
        let name = formula_in(q).and_then(|e| e.split_once('(').map(|(n, _)| format!("{}(", n.trim()))).unwrap_or_else(|| "f(".into());
        let at = q.match_indices(name.as_str()).map(|(i, _)| &q[i + name.len()..]).filter_map(|r| r.split_once(')').map(|(a, _)| a.trim())).find(|a| *a != "x" && !a.is_empty() && a.chars().all(|c| c.is_ascii_digit() || "-+/.,eπpi√ln()".contains(c)));
        let derivative = ["dériv", "deriv", "'(", "مشتق", "tangent", "مماس", "limite", "limit", "نهاية"].iter().any(|w| low.contains(w));
        if let (Some(a), false) = (at, derivative) {
            return Some(format!("value {f} at {}", a.replace(',', ".")));
        }
        // "aire entre la courbe de f et l'axe des abscisses entre 0 et 3".
        if ["aire", "area", "مساحة", "المساحة"].iter().any(|w| low.contains(w)) {
            if let Some((a, b)) = bounds(q) {
                return Some(format!("area {f} from {a} to {b}"));
            }
        }
    }
    // "décomposer 360 (en facteurs premiers)", "est-ce que 97 est premier", "حلل 360".
    let low = q.to_lowercase();
    if ["décompos", "decompos", "facteurs premiers", "est premier", "est-il premier", "is prime", "prime factor", "عوامل أولية", "حلل", "عدد أولي"].iter().any(|w| low.contains(w)) {
        if let [n] = &data_numbers(q)[..] {
            return Some(format!("factor {n}"));
        }
    }
    let t = q.replace(' ', "");
    // C(n,k), C(n;k)
    if let Some(i) = t.find("C(") {
        let inner = &t[i + 2..t[i..].find(')').map(|k| k + i)?];
        if let Some((n, k)) = inner.split_once([',', ';']) {
            // A point C(0,1) of a barycentre or a plane is not a combination.
            let point = t[i..].split_once(')').is_some_and(|(_, r)| r.starts_with(':')) || ["bary", "مرجح", "point", "plan", "repère", "repere", "معلم"].iter().any(|w| t.to_lowercase().contains(w));
            let (n, k) = (n.parse::<u64>(), k.parse::<u64>());
            if !point && matches!((&n, &k), (Ok(n), Ok(k)) if k <= n) && (i == 0 || !t.as_bytes()[i - 1].is_ascii_alphanumeric()) {
                let (n, k) = (n.unwrap(), k.unwrap());
                return Some(format!("comb {n} {k}"));
            }
        }
    }
    // ax + by = c in integers (ℤ², Z², "entiers"): before the complex reading of "z²".
    if ["Z²", "ℤ²", "ZxZ", "entiers", "ℤ×ℤ"].iter().any(|w| t.contains(w)) {
        if let Some(eq) = q.split_whitespace().find(|w| w.contains('x') && w.contains('y') && w.contains('=')) {
            let (l, c) = eq.split_once('=')?;
            let l = l.replace('-', "+-");
            let coef = |v: char| -> Option<i64> {
                let term = l.split('+').find(|p| p.ends_with(v))?;
                let k = term.trim_end_matches(v);
                Some(match k { "" => 1, "-" => -1, k => k.parse().ok()? })
            };
            if let (Some(a), Some(b), Ok(c)) = (coef('x'), coef('y'), c.trim().parse::<i64>()) {
                return Some(format!("dioph {a} {b} {c}"));
            }
        }
    }
    // ax ≡ b [n], ax ≡ b mod n
    if let Some(i) = q.find('≡') {
        let t = q[i..].replace(' ', "");
        let i = 0;
        let left = q[..q.find('≡').unwrap_or(0)].split_whitespace().last().unwrap_or("");
        let a = left.strip_suffix('x').map(|k| match k { "" => Some(1), k => k.parse::<i64>().ok() }).flatten();
        let right = &t[i + '≡'.len_utf8()..];
        let b: String = right.chars().take_while(|c| c.is_ascii_digit() || *c == '-').collect();
        let n: String = right[b.len()..].trim_start_matches(['[', '(']).trim_start_matches("mod").chars().take_while(|c| c.is_ascii_digit()).collect();
        if let (Some(a), false, false) = (a, b.is_empty(), n.is_empty()) {
            return Some(format!("congr {a} {b} {n}"));
        }
    }
    // A sequence u(n+1) = …, with u0.
    for head in ["u(n+1)=", "un+1=", "u_(n+1)=", "u_{n+1}=", "u_n+1="] {
        if let Some(i) = t.find(head) {
            // The right side ends at a separator or the next statement.
            let after = &t[i + head.len()..];
            let end = [",", ";", "et", "avec", "and", "with", "u0", "u(0)", "u_0"].iter().filter_map(|w| after.find(w)).min().unwrap_or(after.len());
            let rhs = after[..end].trim_end_matches(['.', ',']);
            let rhs = rhs.replace("u(n)", "u").replace("u_n", "u").replace("un", "u");
            let u0 = ["u0=", "u(0)=", "u_0="].iter().find_map(|h| {
                t.find(h).map(|j| t[j + h.len()..].chars().take_while(|c| c.is_ascii_digit() || matches!(c, '-' | '.' | '/')).collect::<String>())
            })?;
            if !rhs.is_empty() && !u0.is_empty() {
                return Some(format!("recur {rhs} ; {u0}"));
            }
        }
    }
    // A differential equation with its initial conditions.
    if t.contains("y'") && !t.contains("x'") {
        let eq = formula_with(q, &['\'']).filter(|f| f.contains('=') && !f.starts_with("y(0)") && !f.starts_with("y'(0)"))?;
        let mut cmd = format!("ode {eq}");
        let value = |j: usize, h: &str| t[j + h.len()..].chars().take_while(|c| c.is_ascii_digit() || matches!(c, '-' | '.' | '/')).collect::<String>();
        if let Some(j) = t.match_indices("y(0)=").map(|(j, _)| j).find(|&j| j == 0 || t.as_bytes()[j - 1] != b'\'') {
            cmd += &format!(" ; y(0) = {}", value(j, "y(0)="));
        }
        if let Some(j) = t.find("y'(0)=") {
            cmd += &format!(" ; y'(0) = {}", value(j, "y'(0)="));
        }
        return Some(cmd);
    }
    None
}

/// The formula of a question: the longest run of words made of math characters
/// ("ln(x-3)+ln(x+4)=ln(4x-2)", "(ln x)^2 - 3 ln x - 10 = 0"), without the text around it.
fn formula_in(q: &str) -> Option<String> {
    formula_with(q, &['x', 'z'])
}

/// The longest math run that contains one of `need`.
fn formula_with(q: &str, need: &[char]) -> Option<String> {
    const FUNS: [&str; 9] = ["ln", "exp", "sin", "cos", "tan", "sqrt", "log", "inf", "e"];
    const SETS: [&str; 12] = ["R", "C", "N", "Z", "Q", "IR", "ℝ", "ℂ", "ℤ", "Z²", "ℤ²", "R²"];
    let mathy = |w: &str| {
        let w = w.trim_end_matches(['.', ',', ';', ':', '?', '؟', '،']);
        !w.is_empty()
            && !SETS.contains(&w)
            // "tangente a x^2" (à without its accent), "y en 0": words, not variables.
            && !["a", "à", "en", "et", "ou"].contains(&w)
            && w.chars().all(|c| c.is_ascii_alphanumeric() || "()^+-*/=<>≤≥.,·√π²³∞|−×'".contains(c))
            // Words are not math, except function names and one-letter variables.
            && w.split(|c: char| !c.is_ascii_alphabetic()).all(|run| run.len() <= 1 || FUNS.contains(&run))
    };
    let words: Vec<&str> = q.split_whitespace().collect();
    let mut best: Option<(usize, String)> = None;
    let mut i = 0;
    while i < words.len() {
        if !mathy(words[i]) {
            i += 1;
            continue;
        }
        let mut j = i;
        while j < words.len() && mathy(words[j]) {
            j += 1;
            // "solve for real x: e^(2x) …": a colon ends the formula; so does a comma after
            // balanced brackets ("y'=4y, y(0)=1"), not the one inside "A(1, 2)".
            let run = words[i..j].join(" ");
            let balanced = run.matches('(').count() == run.matches(')').count();
            if words[j - 1].ends_with(':') || (words[j - 1].len() > 1 && words[j - 1].ends_with(',') && balanced) {
                break;
            }
        }
        let run = words[i..j].join(" ").trim_end_matches(['.', ',', ';', ':', '?', '؟', '،']).to_string();
        let ops = run.chars().filter(|c| "()^+-*/=<>≤≥√²−".contains(*c)).count();
        if ops > 0 && run.contains(need) && best.as_ref().is_none_or(|b| run.len() > b.0) {
            best = Some((run.len(), run));
        }
        i = j;
    }
    best.map(|b| b.1)
}

/// The model's command with the question's own formula, when the engine reads it.
/// The whole numbers of a question, without exercise labels and years ("Exercice 2 :",
/// "تمرين 1", "Bac 2022").
fn data_numbers(q: &str) -> Vec<String> {
    let low = q.to_lowercase();
    let mut out = Vec::new();
    let mut it = low.char_indices().peekable();
    while let Some((i, c)) = it.next() {
        if !c.is_ascii_digit() || low[..i].ends_with(|p: char| p.is_ascii_alphanumeric() || p == '.' || p == ',' || p == '^') {
            continue;
        }
        let mut n = c.to_string();
        while let Some(&(_, d)) = it.peek() {
            if !d.is_ascii_digit() {
                break;
            }
            n.push(d);
            it.next();
        }
        let before = low[..i].trim_end();
        // "Exercice n° 1", "Exo N°2", "تمرين رقم 3".
        let before = ["n°", "nº", "no.", "numéro", "numero", "رقم", "#"].iter().find_map(|m| before.strip_suffix(m)).map_or(before, str::trim_end);
        let label = ["exercice", "exercise", "ex", "exo", "تمرين", "التمرين", "bac", "باك", "question", "partie", "part", "سؤال"].iter().any(|w| before.ends_with(w));
        let year = n.len() == 4 && (n.starts_with("19") || n.starts_with("20")) && ["bac", "باك", "session", "دورة"].iter().any(|w| before.ends_with(w));
        if !label && !year {
            out.push(n);
        }
    }
    out
}

/// The numbers that name the exercise, not its data: "Exercice 2", "Exo n° 3", "تمرين 1",
/// "Bac 2022", "session 2019".
fn label_numbers(q: &str) -> Vec<String> {
    let low = q.to_lowercase();
    let mut out = Vec::new();
    for w in ["exercice", "exercise", "exo", "ex", "تمرين", "التمرين", "bac", "باك", "question", "partie", "part", "سؤال", "session", "دورة"] {
        for (i, _) in low.match_indices(w) {
            if low[..i].ends_with(|c: char| c.is_alphabetic()) {
                continue;
            }
            let rest = low[i + w.len()..].trim_start();
            if rest.starts_with(|c: char| c.is_alphabetic() && !matches!(c, 'n')) {
                continue;
            }
            let rest = ["n°", "nº", "no.", "numéro", "numero", "رقم", "#"].iter().find_map(|m| rest.strip_prefix(m)).unwrap_or(rest).trim_start();
            let n: String = rest.chars().take_while(char::is_ascii_digit).collect();
            if !n.is_empty() {
                out.push(n.trim_start_matches('0').to_string());
            }
        }
    }
    out
}

pub fn verbatim(call: &str, q: &str, l: Lang) -> Option<String> {
    let (verb, expr) = call.split_once(' ')?;
    // Divisibility: the numbers of the question, not "Exercice 1" or "Bac 2022".
    let need = match verb {
        "factor" => 1,
        "gcd" | "bezout" | "lcm" => 2,
        _ => 0,
    };
    if need > 0 {
        let nums = data_numbers(q);
        if nums.len() == need {
            let cmd = format!("{verb} {}", nums.join(" "));
            return (cmd != call && mathe::run(&cmd, l).is_ok()).then_some(cmd);
        }
        return None;
    }
    // A matrix: the one written in the question, rows split by ";".
    if verb == "matrix" {
        let (op, rest) = expr.split_once(' ')?;
        let open = q.find('[')?;
        let close = open + q[open..].find(']')?;
        let rows: Vec<String> = q[open + 1..close].split(';').map(|r| r.split([' ', ',']).filter(|x| !x.is_empty()).collect::<Vec<_>>().join(" ")).collect();
        let lit = format!("[{}]", rows.join(" ; "));
        let tail = rest.rsplit_once(']').map_or("", |(_, t)| t);
        let cmd = format!("matrix {op} {lit}{tail}");
        return (cmd != call && mathe::run(&cmd, l).is_ok()).then_some(cmd);
    }
    if verb == "complex" {
        let f = formula_with(q, &['i'])?;
        let cmd = format!("complex {f}");
        return (cmd != call && mathe::run(&cmd, l).is_ok()).then_some(cmd);
    }
    // A tangent or a limit: the function from the question, the point from the model.
    if verb == "tangent" || verb == "limit" {
        let (_, at) = expr.rsplit_once(" at ")?;
        let mut f = formula_in(q)?;
        if let Some((lhs, rhs)) = f.split_once('=') {
            let lhs = lhs.trim();
            if lhs.len() <= 5 && (lhs.ends_with("(x)") || lhs == "y") {
                f = rhs.trim().to_string();
            } else {
                return None;
            }
        }
        let cmd = format!("{verb} {f} at {at}");
        return (cmd != call && mathe::run(&cmd, l).is_ok()).then_some(cmd);
    }
    if !["solve", "solvec", "derive", "study", "primitive"].contains(&verb) {
        return None;
    }
    let mut f = formula_in(q)?;
    let relation = f.contains(['=', '<', '>', '≤', '≥']);
    if verb.starts_with("solve") {
        if !relation {
            return None;
        }
    } else if let Some((lhs, rhs)) = f.split_once('=') {
        // "f(x) = x² ln x": the function, not the equation.
        let lhs = lhs.trim();
        if lhs.len() <= 5 && (lhs.ends_with("(x)") || lhs == "y") {
            f = rhs.trim().to_string();
        } else {
            return None;
        }
    }
    let norm = |s: &str| s.chars().filter(|c| !c.is_whitespace()).collect::<String>();
    if norm(&f) == norm(expr) {
        return None;
    }
    let cmd = format!("{verb} {f}");
    mathe::run(&cmd, l).is_ok().then_some(cmd)
}

/// Runs an engine command directly (`derive x^2`, `study ln(x)/x`, …).
#[unsafe(no_mangle)]
pub extern "C" fn mb_run(command: *const c_char, lang_code: *const c_char) -> *mut c_char {
    let (c, l) = (text(command), lang(lang_code));
    guarded(|| worked_json(&c, mathe::run(&c, l)))
}

/// A verified multiple-choice question for a chapter.
/// `{"ok":true,"question":…,"choices":[…],"right":2,"steps":[…],"answer":…}`
#[unsafe(no_mangle)]
pub extern "C" fn mb_quiz(chapter: *const c_char, seed: u64, lang_code: *const c_char) -> *mut c_char {
    let (ch, l) = (text(chapter), lang(lang_code));
    guarded(|| match mathe::quiz::quiz(&ch, seed, l) {
        Ok(q) => {
            let choices: Vec<String> = q.choices.iter().map(|c| json_str(c)).collect();
            let steps: Vec<String> = q.worked.steps.iter().map(|s| json_str(s)).collect();
            format!(
                "{{\"ok\":true,\"question\":{},\"choices\":[{}],\"right\":{},\"steps\":[{}],\"answer\":{}}}",
                json_str(&q.worked.question),
                choices.join(","),
                q.right,
                steps.join(","),
                json_str(&q.worked.answer)
            )
        }
        Err(e) => format!("{{\"ok\":false,\"error\":{}}}", json_str(&format!("{e:?}"))),
    })
}

/// A quiz on a given exercise (its numbers varied each time). Same JSON as `mb_quiz`.
#[unsafe(no_mangle)]
pub extern "C" fn mb_quiz_cmd(command: *const c_char, seed: u64, lang_code: *const c_char) -> *mut c_char {
    let (c, l) = (text(command), lang(lang_code));
    guarded(|| quiz_json(mathe::quiz::quiz_from(&c, seed, l)))
}

fn quiz_json(r: Result<mathe::quiz::Quiz, mathe::MathError>) -> String {
    match r {
        Ok(q) => {
            let choices: Vec<String> = q.choices.iter().map(|c| json_str(c)).collect();
            let steps: Vec<String> = q.worked.steps.iter().map(|s| json_str(s)).collect();
            format!(
                "{{\"ok\":true,\"question\":{},\"choices\":[{}],\"right\":{},\"steps\":[{}],\"answer\":{}}}",
                json_str(&q.worked.question),
                choices.join(","),
                q.right,
                steps.join(","),
                json_str(&q.worked.answer)
            )
        }
        Err(e) => format!("{{\"ok\":false,\"error\":{}}}", json_str(&format!("{e:?}"))),
    }
}

/// The curve of f on [lo, hi]: `{"ok":true,"x":[…],"y":[…|null]}`.
#[unsafe(no_mangle)]
pub extern "C" fn mb_plot(f: *const c_char, lo: f64, hi: f64, n: u32) -> *mut c_char {
    let f = text(f);
    guarded(|| match mathe::plot(&f, lo, hi, n as usize) {
        Ok(pts) => {
            let xs: Vec<String> = pts.iter().map(|p| format!("{:.5}", p.0)).collect();
            let ys: Vec<String> = pts.iter().map(|p| p.1.filter(|v| v.is_finite()).map_or("null".into(), |v| format!("{v:.6}"))).collect();
            format!("{{\"ok\":true,\"x\":[{}],\"y\":[{}]}}", xs.join(","), ys.join(","))
        }
        Err(e) => format!("{{\"ok\":false,\"error\":{}}}", json_str(&format!("{e:?}"))),
    })
}

/// Frees a string returned by the library.
#[unsafe(no_mangle)]
pub extern "C" fn mb_free(s: *mut c_char) {
    if !s.is_null() {
        // SAFETY: `s` was created by `CString::into_raw` in this library.
        drop(unsafe { CString::from_raw(s) });
    }
}

#[cfg(test)]
mod verbatim_tests {
    use super::*;

    #[test]
    fn formulas_are_copied_from_the_question() {
        assert_eq!(formula_in("Résoudre ln(x-3)+ln(x+4)=ln(4x-2)").as_deref(), Some("ln(x-3)+ln(x+4)=ln(4x-2)"));
        assert_eq!(formula_in("حل في R المعادلة ln(x-3)+ln(x+4)=ln(4x-2)").as_deref(), Some("ln(x-3)+ln(x+4)=ln(4x-2)"));
        assert_eq!(formula_in("Résoudre (ln x)^2 - 3 ln x - 10 = 0.").as_deref(), Some("(ln x)^2 - 3 ln x - 10 = 0"));
        assert_eq!(formula_in("Calcule la dérivée de x^2 ln x").as_deref(), Some("x^2 ln x"));
        assert_eq!(formula_in("Bonjour, comment ça va ?"), None);
        let l = Lang::Fr;
        assert_eq!(verbatim("solve ln(x-3)+ln(x)=4", "Résoudre ln(x-3)+ln(x+4)=ln(4x-2)", l).as_deref(), Some("solve ln(x-3)+ln(x+4)=ln(4x-2)"));
        assert_eq!(verbatim("solve (x)^2 - 3 ln x - 10 = 0", "Résoudre (ln x)^2 - 3 ln x - 10 = 0", l).as_deref(), Some("solve (ln x)^2 - 3 ln x - 10 = 0"));
        assert_eq!(verbatim("study x^2", "Étudier la fonction f(x) = (x^2+1)/(x-1)", l).as_deref(), Some("study (x^2+1)/(x-1)"));
        // Same formula, or a command with other parts: unchanged.
        assert_eq!(verbatim("derive x^2 ln x", "Calcule la dérivée de x^2 ln x", l), None);
        assert_eq!(verbatim("limit ln(x)/x at +inf", "limite de ln(x)/x en +inf", l), None);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    fn call(p: *mut c_char) -> String {
        let s = unsafe { CStr::from_ptr(p) }.to_string_lossy().into_owned();
        mb_free(p);
        s
    }

    #[test]
    fn school_words_and_derivative_points() {
        assert_eq!(school_words("Calculer 6!").as_deref(), Some("fact 6"));
        assert_eq!(school_words("Si n! = 24"), None);
        assert_eq!(school_words("Calculer la moyenne de la série 4, 8, 10, 14").as_deref(), Some("stats 4, 8, 10, 14"));
        assert_eq!(school_words("mean of 2, 4, 9").as_deref(), Some("stats 2, 4, 9"));
        assert_eq!(school_words("moyenne de 3x + 7 entre 2 et 3"), None);
        assert_eq!(school_words("mean 7x^2 + 5x + 1 from 1 to 3"), None);
        assert_eq!(school_words("moyenne de 1/x sur [1;4]"), None);
        assert_eq!(school_words("Calculer la probabilité de A sachant B si P(A∩B) = 0,3 et P(B) = 0,6").as_deref(), Some("cond 0.3 ; 0.6"));
        assert_eq!(school_words("Calculer la somme des entiers de 1 à 50").as_deref(), Some("sum k from 1 to 50"));
        assert_eq!(school_words("Calculer 1 + 2 + ... + 100").as_deref(), Some("sum k from 1 to 100"));
        assert_eq!(school_words("Quel est le reste de la division euclidienne de 3^20 par 7 ?").as_deref(), Some("powmod 3 20 7"));
        assert_eq!(school_words("Find the remainder of 2^15 divided by 9").as_deref(), Some("powmod 2 15 9"));
        assert_eq!(derivative_point("Soit f(x) = x^2 - 3x. Calculer f'(4)").as_deref(), Some("4"));
        assert_eq!(derivative_point("Calculer f'(x)"), None);
        assert_eq!(derivative_point("Calculer f'(π) pour f(x) = cos(x)").as_deref(), Some("π"));
        assert_eq!(derivative_point("La vitesse est v(x) = x^2 + 1. Calculer v'(2)").as_deref(), Some("2"));
        assert_eq!(derivative_point("Calculer l'(2x + 1)"), None);
        assert_eq!(derivative_point("Calculer la dérivée de f(x) = sin(2x) en x = π/4").as_deref(), Some("π/4"));
        // f'(4): the value comes with the derivative.
        let (_, w) = ask(None, "Soit f(x) = x^2 - 3x. Calculer f'(4)", Lang::Fr);
        assert!(w.as_ref().is_ok_and(|w| w.answer.contains("f'(4) = 5") && w.verified), "{w:?}");
    }

    #[test]
    fn recurrences_as_written() {
        assert_eq!(recurrence_words("Soit (Un) définie par U0 = 2 et Un+1 = 3Un - 2. Calculer U3").as_deref(), Some("recur 3u-2 ; 2 ; 3"));
        assert_eq!(recurrence_words("u0 = 1 et u(n+1) = 2u(n) + 3, exprimer un en fonction de n").as_deref(), Some("recur 2u+3 ; 1"));
        assert_eq!(recurrence_words("Un = 2n + 1"), None);
    }

    #[test]
    fn value_of_a_named_function() {
        assert_eq!(notation("g(x) = x^2 + 1, calculer g(3)").as_deref(), Some("value x^2 + 1 at 3"));
        assert_eq!(notation("f(x) = x^2 + 1, calculer f(3)").as_deref(), Some("value x^2 + 1 at 3"));
        // A term of an explicit sequence, and the value verb with n.
        assert_eq!(explicit_sequence("Soit la suite u_n = 3n - 2. Calculer u_10").as_deref(), Some("value 3n-2 at 10"));
        assert_eq!(mathe::run("value 3n-2 at 10", Lang::Fr).unwrap().answer, "u₁₀ = 28");
        // A parameter has no value to give: not "f(10) = 3n - 2 ✓".
        assert!(mathe::run("value 3n - 2 + m at 10", Lang::Fr).is_err());
    }

    #[test]
    fn integrals_complex_numbers_and_percentages_in_words() {
        // The bounds as written: the model once turned π/2 into π.
        assert_eq!(integral_words("What is the integral of cos(x) from 0 to pi/2?").as_deref(), Some("integral cos(x) from 0 to π/2"));
        assert_eq!(integral_words("Calculer l'intégrale de 1 à e de 1/x dx").as_deref(), Some("integral 1/x from 1 to e"));
        assert_eq!(integral_words("Calculer l'intégrale de x^2 entre 0 et 3").as_deref(), Some("integral x^2 from 0 to 3"));
        // "cos x" without brackets: the function stays (it once became ∫ x dx).
        assert_eq!(integral_words("integral cos x from 2 to 4").as_deref(), Some("integral cos x from 2 to 4"));
        assert_eq!(integral_words("احسب التكامل I = ∫ (cos x) dx بين 0 و 2"), None);
        assert_eq!(integral_words("احسب التكامل من 0 إلى 2 للدالة 2x").as_deref(), Some("integral 2x from 0 to 2"));
        assert_eq!(integral_words("Calculer l'intégrale de e^(2x) de 0 à ln(2)").as_deref(), Some("integral e^(2x) from 0 to ln(2)"));
        assert_eq!(mathe::run("integral e^(2x) from 0 to ln(2)", Lang::Fr).unwrap().answer, "∫ e^(2x) dx de 0 à ln(2) = 3/2");
        assert_eq!(notation("Calculer le module de z = -3 + 4i").as_deref(), Some("complex -3 + 4i"));
        assert_eq!(mathe::run("complex -3 + 4i", Lang::Fr).unwrap().answer, "z = -3 + 4i, |z| = 5, arg(z) ≈ 2,2143");
        assert_eq!(school_words("What is 15 % of 240?").as_deref(), Some("percent 15 240"));
        assert_eq!(mathe::run("percent 12.5 80", Lang::Ar).unwrap().answer, "12.5 % من 80 = 10".replace("12.5", "12,5"));
        assert_eq!(school_words("60 % des élèves ; probabilité de 2 filles parmi 3"), None);
    }

    #[test]
    fn probability_words_only_the_fair_cases() {
        let p = probability_words;
        assert_eq!(p("On lance 3 fois une pièce, probabilité d'obtenir exactement 2 piles").as_deref(), Some("binom 3 1/2 2"));
        // The count before the verb, and "both".
        assert_eq!(p("Two balls are drawn at once from a bag with 4 red and 6 blue balls. What is the probability that both are red?").as_deref(), Some("draw 4 6 2 2"));
        assert_eq!(p("On lance 4 fois un dé, probabilité d'obtenir 2 fois le 6").as_deref(), Some("binom 4 1/6 2"));
        // Biased coin, another event on the die: not the 1/2 or 1/6 case.
        assert_eq!(p("On lance 3 fois une pièce truquée (p = 0,6), probabilité d'obtenir exactement 2 piles"), None);
        assert_eq!(p("On lance 3 fois un dé, probabilité d'obtenir 2 fois un nombre pair"), None);
        assert_eq!(p("On lance 3 fois un dé, probabilité d'obtenir au moins 1 fois le 6"), None);
        assert_eq!(p("Une urne contient 3 boules rouges et 5 noires, on tire 2 boules simultanément, probabilité d'avoir 2 rouges").as_deref(), Some("draw 3 5 2 2"));
        assert_eq!(p("Une urne contient 2 boules blanches et 3 noires. On tire successivement avec remise 2 boules. Probabilité d'obtenir 2 blanches").as_deref(), Some("binom 2 2/5 2"));
        assert_eq!(p("On tire successivement sans remise 2 boules d'une urne contenant 3 rouges et 2 vertes. Probabilité d'avoir 2 rouges").as_deref(), Some("draw 3 2 2 2"));
        assert_eq!(p("احسب احتمال الحصول على الرقم 3 عند رمي نرد مرة واحدة").as_deref(), Some("binom 1 1/6 1"));
        assert_eq!(p("كيس يحتوي على 3 كرات حمراء و 5 كرات سوداء، نسحب في آن واحد كرتين، احسب احتمال الحصول على كرتين حمراوين").as_deref(), Some("draw 3 5 2 2"));
        assert_eq!(p("Une urne contient 3 boules rouges, 2 vertes et 1 noire. On tire simultanément 2 boules. Probabilité d'obtenir 1 rouge et 1 verte").as_deref(), Some("drawk 3 2 1 ; 1 1 0"));
        assert_eq!(p("Une urne contient 5 boules rouges et 5 noires. On tire successivement avec remise 4 boules. Probabilité d'obtenir au moins 1 rouge"), None);
        assert_eq!(p("On lance 3 fois une pièce. Probabilité d'obtenir au moins 2 piles"), None);
        // Three colours: the others count together; "ouvert" is not green.
        assert_eq!(p("Une urne ouverte contient 3 boules rouges, 2 vertes et 4 noires, on tire 2 boules simultanément, probabilité d'avoir 2 rouges").as_deref(), Some("draw 3 6 2 2"));
    }

    #[test]
    fn commands_and_quizzes_through_the_c_abi() {
        let c = CString::new("derive x^2").unwrap();
        let fr = CString::new("fr").unwrap();
        let r = call(mb_ask(std::ptr::null_mut(), c.as_ptr(), fr.as_ptr()));
        assert!(r.contains("\"ok\":true") && r.contains("2x"), "{r}");
        let bad = CString::new("bonjour").unwrap();
        assert!(call(mb_run(bad.as_ptr(), fr.as_ptr())).contains("\"ok\":false"));
        for ch in mathe::quiz::CHAPTERS {
            let chc = CString::new(ch).unwrap();
            let q = call(mb_quiz(chc.as_ptr(), 7, fr.as_ptr()));
            assert!(q.contains("\"ok\":true") && q.contains("\"choices\":["), "{ch}: {q}");
        }
    }
}
