#!/usr/bin/env python3
"""Measures the whole pipeline on training/frozen_questions.txt (never used for tuning):
correct ✓, WRONG ✓, answered without ✓, refused. An expected answer may list
alternatives separated by " ~ " (3/8 ~ 0,375).

    python3 tools/check_frozen.py [training/blind_questions.txt] [-v]   (after `cargo build --release --examples` in core/)
"""
import pathlib
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent
path = root / next((a for a in sys.argv[1:] if not a.startswith("-")), "training/frozen_questions.txt")
rows = [l.rsplit("|", 1) for l in path.read_text(encoding="utf-8").splitlines() if l and not l.startswith("#")]
out = subprocess.run([root / "core/target/release/examples/ask", root / "app/assets/tutor.mbai"], input="\n".join(q for q, _ in rows) + "\n",
                     capture_output=True, text=True).stdout.splitlines()
kinds = {"correct": [], "WRONG ✓": [], "no ✓": [], "refused": []}
for (q, want), o in zip(rows, out):
    cols = o.split("\t")
    answer = cols[2] if len(cols) > 2 else o
    if answer.startswith("ERR") or answer.startswith("PANIC"):
        k = "refused"
    elif not answer.rstrip().endswith("✓"):
        k = "no ✓"
    else:
        k = "correct" if any(w in answer for w in want.split(" ~ ")) else "WRONG ✓"
    kinds[k].append((q, cols[1] if len(cols) > 1 else "", answer, want))
n = len(rows)
print("  ".join(f"{k} {len(v)}/{n} ({len(v) / n:.0%})" for k, v in kinds.items()))
for k in ("WRONG ✓", "no ✓") + (("refused",) if "-v" in sys.argv else ()):
    for q, call, a, want in kinds[k]:
        print(f"[{k}] {q}\n    {call} → {a[:110]}\n    expected: {want}")
sys.exit(1 if kinds["WRONG ✓"] else 0)
