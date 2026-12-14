#!/usr/bin/env python3
"""Accuracy of the tutor on held-out phrasings: model alone and router + model (exact command),
then the whole app (`ask`: rules, notation, task check), judged on the answer: the gold
command's answer, given with ✓, is correct; another answer with ✓ is a WRONG ✓.

    python3 eval_tutor.py ~/major_bac_AI_colab/run2/tutor.mbai [n]
"""
import collections
import json
import random
import subprocess
import sys

model = sys.argv[1]
n = int(sys.argv[2]) if len(sys.argv) > 2 else 800
rows = [json.loads(l) for l in open("../data/intents.jsonl", encoding="utf-8")]
last = {}
for r in rows:
    l, c, i = r["tpl"].split("|")
    last[(l, c)] = max(last.get((l, c), 0), int(i))
held = [r for r in rows if "similarity" not in r["tpl"] and last[tuple(r["tpl"].split("|")[:2])] > 0 and int(r["tpl"].split("|")[2]) == last[tuple(r["tpl"].split("|")[:2])]]
random.Random(0).shuffle(held)
held = held[:n]
inp = "\n".join(r["q"] for r in held) + "\n"
for mode in ("--batch", "--hybrid"):
    out = subprocess.run(["../core/target/release/tutor", model, mode], input=inp, capture_output=True, text=True).stdout.splitlines()
    ok = sum(o == r["call"] for r, o in zip(held, out))
    by = collections.Counter()
    for r, o in zip(held, out):
        by[r["lang"], o == r["call"]] += 1
    langs = {l: by[l, True] / max(1, by[l, True] + by[l, False]) for l in ("fr", "ar", "en")}
    errs = collections.Counter(r["tpl"].rsplit("|", 1)[0] + "→" + (o.split() or [""])[0] for r, o in zip(held, out) if o != r["call"])
    print(f"{mode[2:]:7} exact {ok}/{len(held)} = {ok / len(held):.1%}   fr {langs['fr']:.0%}  ar {langs['ar']:.0%}  en {langs['en']:.0%}")
    print("         top errors:", errs.most_common(6))

# The whole app, as the student gets it: the answer, not the command text.
ask = "../core/target/release/examples/ask"
got = subprocess.run([ask, model], input="\n".join(f"{r['lang']}|{r['q']}" for r in held) + "\n", capture_output=True, text=True).stdout.splitlines()
gold = subprocess.run([ask, model], input="\n".join(f"{r['lang']}|{r['call']}" for r in held) + "\n", capture_output=True, text=True).stdout.splitlines()
right = wrong = refused = 0
for g, o in zip(gold, got):
    a, b = (g.split("\t") + ["", ""])[2], (o.split("\t") + ["", ""])[2]
    if not b.endswith("✓"):
        refused += 1
    elif a == b:
        right += 1
    else:
        wrong += 1
        print(f"  WRONG ✓ {o.split(chr(9))[0][:110]}\n      got {b[:110]}\n      gold {a[:110]}")
n = len(held)
print(f"app     correct {right}/{n} = {right / n:.1%}   WRONG ✓ {wrong} ({wrong / n:.1%})   refused or no ✓ {refused} ({refused / n:.1%})")
# A wrong answer marked verified fails the build (tools/build_apk.sh).
sys.exit(1 if wrong else 0)
