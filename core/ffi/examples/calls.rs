//! The command the app runs for each question on stdin (model, router, rules, then the
//! question's own formula): `calls model.mbai < questions.txt`. For training/eval_tutor.py.
use std::io::BufRead;

fn main() {
    let path = std::env::args().nth(1).expect("model file");
    let m = tutor::Model::load(&std::fs::read(path).expect("model file")).expect("model");
    let mut st = tutor::State::new(&m);
    let router = tutor::Router::default();
    for line in std::io::stdin().lock().lines() {
        let q = line.unwrap_or_default();
        let c = m.answer(&mut st, &router, &q);
        println!("{}", majorbac::verbatim(&c, &q, mathe::Lang::Fr).unwrap_or(c));
    }
}
