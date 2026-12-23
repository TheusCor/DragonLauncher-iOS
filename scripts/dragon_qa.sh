#!/usr/bin/env bash
# Run from anywhere in a checkout. Reports contain synthetic inputs only.
set -euo pipefail
cd "$(dirname "$0")/.."
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
out="${1:-artifacts/dragon-qa}"
mkdir -p "$out"
cc="${CC:-cc}"
flags=(-std=c11 -O2 -Wall -Wextra -Werror)
python3 tests/dragon_menu_fit_test.py
python3 tests/dragon_guide_test.py
python3 tests/dragon_guided_test.py
python3 tests/dragon_perf_menu_test.py
python3 tests/dragon_pointer_test.py
python3 tests/dragon_log_test.py
python3 tests/dragon_thermal_wiring_test.py
python3 tests/dragon_stability_test.py
"$cc" "${flags[@]}" tests/dragon_thermal_test.c -o "$work/thermal"
"$work/thermal"
python3 tests/dragon_home_pacing_test.py
"$cc" "${flags[@]}" tests/dragon_home_pacing_test.c -lm -o "$work/home"
"$work/home"
python3 tests/dragon_performance_test.py
python3 tests/dragon_profiler_wiring_test.py
python3 tests/dragon_report_test.py
python3 tests/dragon_events_test.py
python3 tests/dragon_correlate_test.py
python3 tests/dragon_engines_test.py
"$cc" "${flags[@]}" tests/dragon_optimizer_test.c -o "$work/optimizer"
"$work/optimizer"
"$cc" "${flags[@]}" tests/dragon_benchmark_test.c -o "$work/bench"
"$work/bench"
"$cc" "${flags[@]}" -O1 -fsanitize=address,undefined -fno-sanitize-recover=all tests/dragon_benchmark_test.c -o "$work/safe"
"$work/safe"
if [[ "$(uname -s)" == Darwin ]]; then
    xcrun --sdk macosx clang -fobjc-arc -fblocks -framework Foundation tests/dragon_profiler_test.m -o "$work/session"
    "$work/session" "$work/mock.json"
    python3 scripts/dragon_report.py "$work/mock.json" --output "$work/mock.md"
    grep -q 'angle' "$work/mock.md" || grep -q 'ANGLE' "$work/mock.md"
fi
for test in steady stutter; do
    "$work/bench" --json "$test" > "$out/$test.json"
    python3 scripts/dragon_report.py "$out/$test.json" --output "$out/$test.md"
done
python3 scripts/dragon_report.py "$out/steady.json" --baseline "$out/steady.json" --output "$work/equal.md"
cat "$out/steady.md" "$out/stutter.md"
