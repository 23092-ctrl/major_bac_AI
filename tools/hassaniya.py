#!/usr/bin/env python3
"""Hassaniya sentences: one file for a native speaker to fill, then copied where they belong.

    python3 tools/hassaniya.py template   # writes docs/hassaniya.tsv (key, Arabic, Hassaniya)
    python3 tools/hassaniya.py collect contributions/*.json   # merges what the app's users sent
    python3 tools/hassaniya.py apply      # reads the filled file → app/assets/mey.json (interface)
                                          #                        and core/mathe/lang/mey.txt (solutions)

Fill only the third column; leave a line empty to keep the Arabic. {0}, {1}… are formulas
and must stay as they are.
"""
import json
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
TSV = ROOT / "docs" / "hassaniya.tsv"
L10N = ROOT / "app" / "lib" / "l10n.dart"
AR = ROOT / "core" / "mathe" / "lang" / "ar.txt"
MEY = ROOT / "core" / "mathe" / "lang" / "mey.txt"
UI = ROOT / "app" / "assets" / "mey.json"
# The sentences the app offers to contributors, most visible first.
TODO = ROOT / "app" / "assets" / "mey_todo.json"
FR = ROOT / "core" / "mathe" / "lang" / "fr.txt"
FIRST = ["ask.welcome", "lesson.ask", "lesson.yes", "lesson.no", "quiz.right", "quiz.wrong", "fu.why",
         "fu.another", "fu.exercise", "fu.check", "chk.right", "chk.wrong", "fu.hello", "fu.thanks",
         "lesson.simpler", "lesson.try", "lesson.good", "lesson.review", "not_understood"]


def ui_strings(lang="ar"):
    """(key, text) of every interface sentence in l10n.dart."""
    src = L10N.read_text(encoding="utf-8")
    out = []
    for m in re.finditer(r"'([\w.]+)':\s*\{(.*?)\}", src, re.S):
        t = re.search(r"'" + lang + r"':\s*'((?:[^'\\]|\\.)*)'", m.group(2))
        if t:
            out.append(("ui." + m.group(1), t.group(1).replace("\\'", "'")))
    return out


def engine_strings(table=AR):
    out = []
    for line in table.read_text(encoding="utf-8").splitlines():
        if "=" in line and not line.startswith("#"):
            k, v = line.split("=", 1)
            out.append(("engine." + k.strip(), v.strip()))
    return out


def template():
    old = {}
    if TSV.exists():
        for line in TSV.read_text(encoding="utf-8").splitlines()[1:]:
            p = line.split("\t")
            if len(p) == 3 and p[2].strip():
                old[p[0]] = p[2]
    rows = ["key\tالعربية\tالحسانية"] + [f"{k}\t{v}\t{old.get(k, '')}" for k, v in ui_strings() + engine_strings()]
    TSV.write_text("\n".join(rows) + "\n", encoding="utf-8")
    print(f"{len(rows) - 1} sentences → {TSV} ({len(old)} already in Hassaniya)")
    # For the app's "help translate" screen: key, Arabic, French (for context).
    fr = dict(ui_strings("fr") + engine_strings(FR))
    items = [(k, v) for k, v in ui_strings() + engine_strings() if k not in old and v.strip() and v != "MajorBacAI"]
    rank = {"ui." + k: i for i, k in enumerate(FIRST)}
    items.sort(key=lambda kv: (rank.get(kv[0], len(FIRST)), not kv[0].startswith("ui.")))
    TODO.write_text(json.dumps([[k, v, fr.get(k, "")] for k, v in items], ensure_ascii=False), encoding="utf-8")
    print(f"{len(items)} sentences offered in the app → {TODO}")


def collect(files):
    """Merges contributions sent from the app: the most frequent translation of each sentence
    wins; disagreements are listed for a native speaker to decide."""
    votes = {}
    for f in files:
        d = json.loads(Path(f).read_text(encoding="utf-8"))
        if d.get("lang") != "mey":
            sys.exit(f"✗ {f}: not a Hassaniya contribution")
        for k, v in d.get("sentences", {}).items():
            v = " ".join(v.split())
            if v:
                votes.setdefault(k, {}).setdefault(v, 0)
                votes[k][v] += 1
    lines = TSV.read_text(encoding="utf-8").splitlines()
    out, added, unsure = [lines[0]], 0, []
    for line in lines[1:]:
        p = (line.split("\t") + ["", ""])[:3]
        if p[0] in votes and not p[2].strip():
            ranked = sorted(votes[p[0]].items(), key=lambda kv: -kv[1])
            if len(ranked) > 1 and ranked[0][1] == ranked[1][1]:
                unsure.append((p[0], p[1], [t for t, _ in ranked]))
            else:
                # Formulas must survive the translation.
                if sorted(re.findall(r"\{\d\}", p[1])) == sorted(re.findall(r"\{\d\}", ranked[0][0])):
                    p[2] = ranked[0][0]
                    added += 1
                else:
                    print(f"✗ {p[0]}: formulas {{0}}, {{1}}… missing, not kept: {ranked[0][0]}")
        out.append("\t".join(p))
    TSV.write_text("\n".join(out) + "\n", encoding="utf-8")
    print(f"{len(files)} files, {added} new sentences in {TSV}")
    for k, ar, options in unsure:
        print(f"? {k} ({ar}): " + " | ".join(options))


def apply():
    ui, engine = {}, []
    rows = []
    for line in TSV.read_text(encoding="utf-8").splitlines()[1:]:
        p = line.split("\t")
        if len(p) >= 3 and p[2].strip():
            rows.append((p[0], p[1], p[2].strip()))
    for k, ar, mey in rows:
        # Formulas must survive the translation.
        if sorted(re.findall(r"\{\d\}", ar)) != sorted(re.findall(r"\{\d\}", mey)):
            sys.exit(f"✗ {k}: the placeholders {{0}}, {{1}}… differ from the Arabic")
        if k.startswith("ui."):
            ui[k[3:]] = mey
        else:
            engine.append(f"{k[7:]} = {mey}")
    UI.write_text(json.dumps(ui, ensure_ascii=False, indent=1), encoding="utf-8")
    head = [l for l in MEY.read_text(encoding="utf-8").splitlines() if l.startswith("#")]
    MEY.write_text("\n".join(head + engine) + "\n", encoding="utf-8")
    print(f"{len(ui)} interface and {len(engine)} solution sentences in Hassaniya")


if __name__ == "__main__":
    cmd = sys.argv[1] if len(sys.argv) > 1 else "template"
    if cmd == "collect":
        collect(sys.argv[2:])
    else:
        {"template": template, "apply": apply}[cmd]()
