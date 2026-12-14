#!/bin/sh
# Rebuilds everything in order: lessons (checked by the engine), the student questions and
# the questions that must be refused (through the whole pipeline), the native library for
# each Android architecture, then the APKs (one per architecture, plus the emulator's).
set -eu
ROOT=$(cd "$(dirname "$0")/.." && pwd)
(cd "$ROOT/core" && cargo build --release && cargo build --release --examples)
python3 "$ROOT/tools/lessons.py"
python3 "$ROOT/tools/check_students.py"
python3 "$ROOT/tools/check_frozen.py"   # fails on any wrong answer marked ✓
(cd "$ROOT/training" && python3 eval_tutor.py "$ROOT/app/assets/tutor.mbai" 800)   # held-out, through the app
"$ROOT/tools/build_android.sh"
cd "$ROOT/app"
flutter build apk --release --split-per-abi "$@"
(cd android && ./gradlew --stop >/dev/null 2>&1 || true)
ls -la build/app/outputs/flutter-apk/*.apk
