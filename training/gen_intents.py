#!/usr/bin/env python3
"""Training pairs for the tutor model: a student's question → the engine command.

    python3 gen_intents.py --count 200000 --seed 1 --out ../data/intents.jsonl

The questions come from the phrasings in prompts/{fr,en,ar}.txt, filled with random
bac-style expressions written the way students type them. Every command is run by the
engine (`mathe batch`) and kept only if it succeeds and is verified.
"""
import argparse
import json
import random
import subprocess
from pathlib import Path

HERE = Path(__file__).resolve().parent
MATHE = HERE.parent / "core" / "target" / "release" / "mathe"
LANGS = ["fr", "ar", "en"]


def load_prompts():
    out = {}
    for lang in LANGS:
        table = {}
        for line in (HERE / "prompts" / f"{lang}.txt").read_text(encoding="utf-8").splitlines():
            if not line.strip() or line.startswith("#") or "|" not in line:
                continue
            cmd, q = (s.strip() for s in line.split("|", 1))
            table.setdefault(cmd, []).append(q)
        out[lang] = table
    return out


# ---- expressions, written like students do ---------------------------------------------

def num(r, lo=-9, hi=9, nonzero=False):
    while True:
        v = r.randint(lo, hi)
        if v or not nonzero:
            return v


def term(c, body):
    """c·body as typed: 3x, -x, x (c = 1), 7 (no body)."""
    if not body:
        return str(c)
    if c == 1:
        return body
    if c == -1:
        return "-" + body
    return f"{c}{body}"


def poly(r, deg, var="x"):
    parts = []
    for d in range(deg, -1, -1):
        c = num(r, -7, 7, nonzero=(d == deg))
        if c == 0:
            continue
        body = "" if d == 0 else var if d == 1 else f"{var}^{d}"
        parts.append(term(c, body))
    s = " + ".join(parts).replace("+ -", "- ")
    return s or "0"


def lin(r, var="x"):
    return poly(r, 1, var)


def wrap(s):
    return f"({s})" if any(ch in s for ch in " +-") else s


def function(r):
    p1, p2 = lin(r), poly(r, 2)
    k = num(r, -3, 3, nonzero=True)
    choices = [
        lambda: poly(r, r.randint(2, 4)),
        lambda: f"{wrap(p1)}/{wrap(lin(r))}",
        lambda: f"{wrap(p2)}/{wrap(lin(r))}",
        lambda: f"{wrap(p1)}e^x",
        lambda: f"{wrap(p1)}e^({term(k, 'x')})",
        lambda: f"x ln x",
        lambda: f"ln(x)/x",
        lambda: f"{wrap(p1)} + ln x",
        lambda: f"x - 1 + ln(x)/x",
        lambda: f"ln({p2.replace('-', '+')} + 10)" if r.random() < 0.3 else f"ln(x^2 + {r.randint(1, 5)})",
        lambda: f"e^x/(e^x + {r.randint(1, 4)})",
        lambda: f"√({lin(r)})" if r.random() < 0.5 else f"sqrt({lin(r)})",
        lambda: f"x e^(-x)",
        lambda: f"(x^2 + {r.randint(1, 5)})/(x - {r.randint(1, 4)})",
        lambda: f"sin({term(k, 'x')})",
        lambda: f"x + {r.randint(1, 3)}e^(-x)",
    ]
    return r.choice(choices)()


def student_style(r, s):
    """Different ways to write the same thing: x² or x^2, ln(x) or ln x, √ or sqrt."""
    if r.random() < 0.3:
        s = s.replace("^2", "²").replace("^3", "³")
    if r.random() < 0.3:
        s = s.replace("ln(x)", "ln x") if r.random() < 0.5 else s.replace("ln x", "ln(x)")
    if r.random() < 0.2:
        s = s.replace(" ", "")
    return s


POINTS = {
    "+inf": {"fr": ["+∞", "plus l'infini", "+inf"], "en": ["+∞", "plus infinity", "infinity"], "ar": ["+∞", "زائد ما لا نهاية"]},
    "-inf": {"fr": ["-∞", "moins l'infini"], "en": ["-∞", "minus infinity"], "ar": ["-∞", "ناقص ما لا نهاية"]},
    "0+": {"fr": ["0 à droite", "0⁺", "0+"], "en": ["0 from the right", "0⁺"], "ar": ["0 على اليمين", "0⁺"]},
    "0-": {"fr": ["0 à gauche", "0⁻"], "en": ["0 from the left", "0⁻"], "ar": ["0 على اليسار", "0⁻"]},
}


def point(r, lang):
    if r.random() < 0.7:
        key = r.choice(list(POINTS))
        return key, r.choice(POINTS[key][lang])
    v = str(r.randint(-3, 3))
    return v, v


def equation(r):
    kinds = [
        lambda: f"{poly(r, 2)} = 0",
        lambda: f"{poly(r, 1)} = {poly(r, 1)}",
        lambda: f"{poly(r, 3)} = 0",
        lambda: f"e^(2x) - {r.randint(2, 5)}e^x + {r.randint(1, 4)} = 0",
        lambda: f"ln(x) = {r.randint(-2, 3)}",
        lambda: f"ln(x)^2 - ln x - {r.choice([2, 6, 12])} = 0",
        lambda: f"({lin(r)})/({lin(r)}) = {r.randint(-3, 3)}",
        lambda: f"|{lin(r)}| = {r.randint(1, 6)}",
        lambda: f"{poly(r, 2)} {r.choice(['>', '<', '>=', '<=', '≥', '≤'])} 0",
        lambda: f"ln(x) > {r.randint(-1, 2)}",
        lambda: f"e^x - {r.randint(1, 5)} <= 0",
    ]
    return r.choice(kinds)()


def cequation(r):
    a, b = r.randint(-4, 4), r.randint(1, 4)
    kinds = [
        lambda: f"z^2 - {2 * a}z + {a * a + b * b} = 0".replace("- -", "+ "),
        lambda: f"z^2 + {r.randint(1, 9)} = 0",
        lambda: f"z^3 = {r.choice([1, 8, 27, -8])}",
        lambda: f"(1 + i)z = {r.randint(1, 5)}",
        lambda: "z^2 - (1 + i)z + i = 0",
        lambda: "z^3 + (1 - i)z^2 + (3 - 2i)z - 5 - 5i = 0",
        lambda: "z^3 - (1 + i)z^2 + (2 + i)z - 2i = 0",
    ]
    return r.choice(kinds)()


def cnumber(r):
    a, b = num(r, -4, 4), num(r, -4, 4, nonzero=True)
    kinds = [
        lambda: f"{a} + {b}i".replace("+ -", "- "),
        lambda: f"(1 + i)/(1 - i)",
        lambda: f"√3 + i",
        lambda: f"(1 + i√3)^{r.randint(2, 4)}",
        lambda: f"{r.randint(1, 3)}e^(iπ/{r.choice([2, 3, 4, 6])})",
        lambda: f"1 - i",
    ]
    return r.choice(kinds)()


def mat(r, n):
    return "[" + " ; ".join(" ".join(str(num(r, -5, 5)) for _ in range(n)) for _ in range(n)) + "]"


def pts(r, k, dim):
    letters = "ABCD"
    return " ".join(f"{letters[i]}({', '.join(str(num(r, -5, 5)) for _ in range(dim))})" for i in range(k))


def make(r, cmd, lang):
    """(arguments for the phrasing, engine command) for one random exercise."""
    if cmd in ("derive", "study", "primitive"):
        f = student_style(r, function(r))
        return {"f": f}, f"{cmd} {f}"
    if cmd == "tangent":
        f = student_style(r, function(r))
        a = str(r.randint(1, 3))
        return {"f": f, "a": a}, f"tangent {f} at {a}"
    if cmd == "limit":
        f = student_style(r, function(r))
        p, pw = point(r, lang)
        return {"f": f, "pw": pw}, f"limit {f} at {p}"
    if cmd in ("integral", "area", "mean"):
        f = student_style(r, r.choice([poly(r, 2), "x e^x", "1/x", "e^(2x)", "2x/(x^2 + 1)", "cos x", lin(r)]))
        a = r.randint(0, 2)
        b = a + r.randint(1, 3)
        return {"f": f, "a": str(a), "b": str(b)}, f"{cmd} {f} from {a} to {b}"
    if cmd == "solve":
        e = student_style(r, equation(r))
        return {"eq": e}, f"solve {e}"
    if cmd == "solvec":
        e = cequation(r)
        return {"eq": e}, f"solvec {e}"
    if cmd in ("similarity", "antisimilarity"):
        zs = ["0", "1", "i", "-1", "-i", "1 + i", "2", "1 - i", "2i", "3 + i", "-1 + 2i"]
        za, zb = r.sample(zs, 2)
        za2, zb2 = r.choice(zs), r.choice(zs)
        while za2 == zb2:
            zb2 = r.choice(zs)
        return {"a": za, "b": za2, "c": zb, "n": zb2}, f"{cmd} {za} -> {za2} ; {zb} -> {zb2}"
    if cmd == "complex":
        z = cnumber(r)
        return {"z": z}, f"complex {z}"
    if cmd == "transform":
        a, b = r.choice(["i", "2", "1 + i", "-1", "3", "(1 + i)", "-i"]), r.choice(["1", "2 - i", "3i", "1 + i"])
        z = f"{a}z + {b}" if not a.startswith("(") else f"{a}z + {b}"
        return {"z": z}, f"transform {z}"
    if cmd == "sequence":
        u = r.choice([f"({lin(r, 'n')})/(n + {r.randint(1, 4)})", f"{r.randint(1, 5)}/n + {r.randint(0, 3)}", f"n^2 - {r.randint(1, 9)}n", f"({r.choice(['1/2', '2', '3', '2/3'])})^n"])
        return {"u": u}, f"sequence {u}"
    if cmd == "recur":
        a = r.choice(["0.5", "2", "1/3", "3", "1", "-1/2"])
        b = r.randint(-4, 4)
        fu = f"{a}uₙ + {b}".replace("+ -", "- ") if a != "1" else f"uₙ + {b}".replace("+ -", "- ")
        u0 = str(r.randint(-3, 5))
        return {"u": fu, "u0": u0}, f"recur {fu.replace('uₙ', 'u')} ; {u0}"
    if cmd == "sum":
        u = r.choice([f"{lin(r, 'k')}", f"{r.randint(1, 5)}·2^k", f"(1/2)^k", "k^2"])
        a, b = r.randint(0, 1), r.choice(["n", str(r.randint(5, 20))])
        if u == "k^2":
            b = str(r.randint(5, 20))
        return {"u": u, "a": str(a), "b": b}, f"sum {u} from {a} to {b}"
    if cmd == "ode":
        k = r.randint(1, 5)
        e = r.choice([f"y' = {num(r, -3, 3, True)}y + {r.randint(-5, 5)}", f"y'' + {k * k}y = 0", f"y'' - {r.randint(1, 5)}y' + {r.randint(1, 6)}y = 0", "y' + y = 0 ; y(0) = 2", "y'' + 4y = 0 ; y(0) = 1 ; y'(0) = 2"])
        return {"eq": e}, f"ode {e}"
    if cmd in ("gcd", "bezout"):
        a, b = r.randint(10, 999), r.randint(10, 999)
        return {"a": str(a), "b": str(b)}, f"{cmd} {a} {b}"
    if cmd == "dioph":
        a, b, c = r.randint(2, 40), r.randint(2, 40), r.randint(1, 100)
        return {"a": str(a), "b": str(b), "c": str(c)}, f"dioph {a} {b} {c}"
    if cmd == "powmod":
        a, n, m = r.randint(2, 15), r.randint(10, 3000), r.randint(3, 13)
        return {"a": str(a), "n": str(n), "m": str(m)}, f"powmod {a} {n} {m}"
    if cmd == "congr":
        a, b, m = r.randint(2, 20), r.randint(1, 20), r.choice([5, 7, 9, 11, 13, 17])
        return {"a": str(a), "b": str(b), "m": str(m)}, f"congr {a} {b} {m}"
    if cmd == "factor":
        n = r.randint(12, 5000)
        return {"n": str(n)}, f"factor {n}"
    if cmd == "comb":
        n = r.randint(4, 20)
        k = r.randint(1, n - 1)
        return {"n": str(n), "k": str(k)}, f"comb {n} {k}"
    if cmd == "binom":
        n = r.randint(3, 12)
        p = r.choice(["1/2", "1/3", "1/4", "2/5", "0.2", "0.3", "0.6"])
        k = r.randint(0, n)
        return {"n": str(n), "p": p, "k": str(k)}, f"binom {n} {p} {k}"
    if cmd == "bayes":
        a, b, c = (r.choice(["0.1", "0.2", "0.3", "0.4", "0.5", "0.6", "0.7", "0.8"]) for _ in range(3))
        return {"a": a, "b": b, "c": c}, f"bayes {a} ; {b} ; {c}"
    if cmd == "fluct":
        p = r.choice(["0.5", "0.3", "0.4", "0.2", "0.6"])
        n = r.choice([50, 100, 200, 400, 1000])
        f = f"{float(p) + r.choice([-0.12, -0.05, 0, 0.04, 0.1]):.2f}"
        return {"p": p, "n": str(n), "c": f}, f"fluct {p} {n} {f}"
    if cmd == "confidence":
        f = r.choice(["0.42", "0.3", "0.55", "0.61", "0.25"])
        n = r.choice([100, 400, 900, 2500])
        return {"p": f, "n": str(n)}, f"confidence {f} {n}"
    if cmd == "system":
        x, y = r.randint(-5, 5), r.randint(-5, 5)
        a, b, c, d = num(r, -4, 4, True), num(r, -4, 4, True), num(r, -4, 4, True), num(r, -4, 4, True)
        if a * d == b * c:
            d += 1 if d != -1 else 2
        e = f"{a}x + {b}y = {a * x + b * y} ; {c}x + {d}y = {c * x + d * y}".replace("+ -", "- ")
        return {"eq": e}, f"system {e}"
    if cmd.startswith("matrix"):
        op = cmd.split()[1]
        m = mat(r, 2 if op in ("eigen", "pow") or r.random() < 0.6 else 3)
        n = r.choice(["2", "3", "5", "n"])
        args = {"mat": m, "n": n}
        return args, f"matrix {op} {m}" + (f" {n}" if op == "pow" else "")
    if cmd == "bary":
        k = r.randint(2, 3)
        p = " ; ".join(f"{q}:{num(r, -3, 4, True)}" for q in pts(r, k, 2).split(" "))
        return {"pts": p}, f"bary {p}"
    if cmd in ("line", "plane", "vectors"):
        k, dim = {"line": (2, 2), "plane": (3, 3), "vectors": (2, 3)}[cmd]
        p = pts(r, k, dim)
        if cmd == "vectors":
            p = p.replace("A(", "u(").replace("B(", "v(")
        return {"pts": p}, f"{cmd} {p}"
    if cmd == "conic":
        a, b = r.randint(1, 9), r.randint(1, 9)
        e = r.choice([f"{a}x^2 + {b}y^2 - {a * b} = 0", f"x^2 - {b}y^2 - {b} = 0", f"y^2 - {2 * a}x = 0", f"x^2 + y^2 - {2 * a}x + {2 * b}y - 4 = 0"])
        return {"eq": e}, f"conic {e}"
    if cmd == "affine":
        a, b = r.choice([("x - y + 1", "x + y"), ("2x", "2y"), ("y", "x"), ("x + 3", "y - 1"), ("-y + 2", "x"), ("3x - 1", "3y + 2")])
        return {"a": a, "b": b}, f"affine {a} ; {b}"
    if cmd == "param":
        a, b = r.choice([("t^2 - 2t", "t^3 - 3t"), ("cos t", "sin(2t)"), ("t + 1/t", "t - 1/t"), ("2cos t", "3sin t"), ("t^2", "t^3")])
        return {"a": a, "b": b}, f"param {a} ; {b}"
    raise KeyError(cmd)


PREFIX = {
    "fr": ["", "", "", "Exercice 1 : ", "Exercice 3. ", "Salut, ", "Bonjour ! ", "Aide-moi : ", "Question : ", "svp ", "Prof, ", "J'ai un exo : ", "Bac 2023 : "],
    "en": ["", "", "", "Exercise 2: ", "Hi, ", "Hello! ", "Help me: ", "Question: ", "please ", "Quick one: ", "Homework: "],
    "ar": ["", "", "", "تمرين 1: ", "سؤال: ", "السلام عليكم، ", "ساعدني: ", "من فضلك ", "باك 2022: ", "أستاذ، "],
}
SUFFIX = {
    "fr": ["", "", "", " stp", " merci", " ?", " svp", " (détailler les étapes)", " s'il vous plaît", " je comprends pas"],
    "en": ["", "", "", " please", " thanks", "?", " step by step", " I'm stuck"],
    "ar": ["", "", "", " من فضلك", " شكرا", " ؟", " مع الشرح", " بالتفصيل"],
}
ACCENTS = str.maketrans("éèêàâùûôîç", "eeeaauuoic")


def noisy(r, q, lang):
    """How students really type: greetings, politeness, no accents, lower case."""
    q = r.choice(PREFIX[lang]) + q + r.choice(SUFFIX[lang])
    if lang == "fr" and r.random() < 0.25:
        q = q.translate(ACCENTS)
    if lang != "ar" and r.random() < 0.2:
        q = q.lower()
    if r.random() < 0.15:
        q = q.rstrip(" ?.!")
    return q


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--count", type=int, default=20000)
    ap.add_argument("--seed", type=int, default=1)
    ap.add_argument("--out", default=str(HERE.parent / "data" / "intents.jsonl"))
    args = ap.parse_args()
    r = random.Random(args.seed)
    prompts = load_prompts()
    cands = []
    while len(cands) < int(args.count * 1.3):
        lang = r.choice(LANGS)
        cmd = r.choice(list(prompts[lang]))
        try:
            fill, call = make(r, cmd, lang)
        except KeyError:
            continue
        ti = r.randrange(len(prompts[lang][cmd]))
        q = prompts[lang][cmd][ti]
        q = q.format_map({**{k: "" for k in "f eq z pw a b c n k m p pts mat u u0".split()}, **fill})
        q = noisy(r, q, lang)
        cands.append({"lang": lang, "q": q, "call": call, "cmd": cmd.split()[0], "tpl": f"{lang}|{cmd}|{ti}"})
    # Keep only the commands the engine solves and verifies.
    res = subprocess.run([str(MATHE), "batch", "fr"], input="\n".join(c["call"] for c in cands) + "\n", capture_output=True, text=True, check=True)
    kept, by = [], {}
    for c, line in zip(cands, res.stdout.splitlines()):
        if line.startswith("ok") and len(kept) < args.count:
            kept.append(c)
            by[c["cmd"]] = by.get(c["cmd"], 0) + 1
    Path(args.out).parent.mkdir(parents=True, exist_ok=True)
    with open(args.out, "w", encoding="utf-8") as fh:
        for c in kept:
            fh.write(json.dumps({k: c[k] for k in ("lang", "q", "call", "tpl")}, ensure_ascii=False) + "\n")
    print(f"{len(kept)} pairs ({len(cands) - len(kept)} candidates rejected) → {args.out}")
    print(sorted(by.items(), key=lambda kv: -kv[1]))


if __name__ == "__main__":
    main()
