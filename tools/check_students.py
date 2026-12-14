#!/usr/bin/env python3
"""Asks training/student_questions.txt and training/must_answer.txt through the whole pipeline and checks each answer.

    python3 tools/check_students.py      (after `cargo build --release --examples` in core/)
"""
import pathlib
import subprocess
import sys

root = pathlib.Path(__file__).resolve().parent.parent
rows = [l.rsplit("|", 1) for l in (root / "training/student_questions.txt").read_text(encoding="utf-8").splitlines() if l and not l.startswith("#")]
out = subprocess.run([root / "core/target/release/examples/ask", root / "app/assets/tutor.mbai"], input="\n".join(q for q, _ in rows) + "\n",
                     capture_output=True, text=True).stdout.splitlines()
# Maths questions with words physics also uses: they must be answered (no over-refusal).
extra = [l.rsplit("|", 1) for l in (root / "training/must_answer.txt").read_text(encoding="utf-8").splitlines() if l and not l.startswith("#")]
out += subprocess.run([root / "core/target/release/examples/ask", root / "app/assets/tutor.mbai"], input="\n".join(q for q, _ in extra) + "\n",
                      capture_output=True, text=True).stdout.splitlines()
rows = rows + extra
bad = 0
for (q, want), o in zip(rows, out):
    cols = o.split("\t")
    answer = cols[2] if len(cols) > 2 else o
    if want not in answer or not answer.rstrip().endswith("✓"):
        bad += 1
        print(f"✗ {q}\n    {cols[1] if len(cols) > 1 else ''} → {answer[:120]}\n    expected: {want}")
print(f"{len(rows) - bad}/{len(rows)} correct")
# Questions that once got a wrong answer marked ✓: now refused (or answered without ✓ by the
# engine on another, correct reading, which this check then shows for review).
refuse = [l for l in (root / "training/must_refuse.txt").read_text(encoding="utf-8").splitlines() if l and not l.startswith("#")]
out = subprocess.run([root / "core/target/release/examples/ask", root / "app/assets/tutor.mbai"], input="\n".join(refuse) + "\n",
                     capture_output=True, text=True).stdout.splitlines()
ticked = [(q, o) for q, o in zip(refuse, out) if o.rstrip().endswith("✓")]
for q, o in ticked:
    print(f"✗ answered with ✓ (must refuse): {q}\n    {o.split(chr(9))[1:]}")
print(f"{len(refuse) - len(ticked)}/{len(refuse)} refused")
sys.exit(1 if bad or ticked else 0)
