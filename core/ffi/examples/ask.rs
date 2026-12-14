//! Questions as the app asks them (`fr|Résoudre x+2=5` per line on stdin), with the command
//! and the answer: `ask model.mbai < questions.txt`. For testing many phrasings at once.
use std::io::BufRead;

fn main() {
    let path = std::env::args().nth(1).expect("model file");
    let mut t = majorbac::Tutor::load(&std::fs::read(path).expect("model file")).expect("model");
    for line in std::io::stdin().lock().lines() {
        let line = line.unwrap_or_default();
        let (l, q) = line.split_once('|').unwrap_or(("fr", &line));
        let lang = match l { "ar" => mathe::Lang::Ar, "en" => mathe::Lang::En, _ => mathe::Lang::Fr };
        // A crash is counted as an answer the student would not get, not a stop.
        let r = std::panic::catch_unwind(std::panic::AssertUnwindSafe(|| majorbac::ask(Some(&mut t), q, lang)));
        let Ok((call, w)) = r else {
            println!("{q}\tPANIC\tPANIC");
            continue;
        };
        if std::env::var_os("STEPS").is_some() {
            if let Ok(w) = &w {
                for s in &w.steps {
                    eprintln!("    | {}", s.replace(['\u{2066}', '\u{2069}'], ""));
                }
            }
        }
        let ans = match w {
            Ok(w) => format!("{}{}", w.answer.replace(['\u{2066}', '\u{2069}'], "").replace('\n', " / "), if w.verified { " ✓" } else { "" }),
            Err(e) => format!("ERR {e:?}"),
        };
        println!("{q}\t{call}\t{ans}");
    }
}
