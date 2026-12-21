#!/usr/bin/env bash
# QA: bash scripts/dragon_hybrid.sh [output directory]
# Private replay (stdout only): bash scripts/dragon_hybrid.sh --replay /tmp/session.json
set -euo pipefail
root=$(cd "$(dirname "$0")/.." && pwd)
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
flags=(-std=c11 -O2 -Wall -Wextra -Werror)
if command -v rustc >/dev/null && rustc --version; then
    rustc --edition=2021 --crate-type=lib --emit=obj -C opt-level=2 -C panic=abort \
        "$root/tests/dragon_hybrid.rs" -o "$work/analysis.o"
    flags+=(-DUSE_RUST "$work/analysis.o")
elif [[ "${GITHUB_ACTIONS:-}" == true ]]; then
    echo "P8 exige rustc no executor GitHub Actions." >&2
    exit 1
fi
"${CC:-cc}" "${flags[@]}" "$root/tests/dragon_hybrid.c" -o "$work/lab"
if [[ "${1:-}" == --replay ]]; then
    python3 - "$2" <<'PY' | "$work/lab" --replay
import json, math, sys
with open(sys.argv[1], encoding="utf-8") as source:
    rows = json.load(source)["samples"]
if not rows:
    sys.exit("Captura vazia.")
def ns(ms):
    if type(ms) not in (int, float) or not math.isfinite(ms) or not 0 <= ms < 1e12:
        sys.exit("Tempo inválido.")
    return round(ms*1_000_000)
events = []
for row in rows:
    if "events" not in row or "segment" not in row:
        sys.exit("Necessária captura com eventos e segmentos.")
    if row["dropped"] or len(row["events"]) != row["over50"]:
        sys.exit("Captura incompleta.")
    segment = row["segment"]
    if type(segment) is not int or not 0 <= segment < 2**64:
        sys.exit("Segmento inválido.")
    events.extend((segment, ns(e["end_ms"]), ns(e["duration_ms"])) for e in row["events"])
if len(events)>8192:
    sys.exit("Limite de 8192 eventos excedido.")
print(len(events))
for event in events:
    print(*event)
PY
else
    out="${1:-$root/artifacts/dragon-qa}"
    mkdir -p "$out"
    {
        echo '# P8 · análise de rajadas na CPU do executor'
        echo
        echo 'Rajada significa duas ou mais pausas de pelo menos 50 ms com até 250 ms entre o fim de uma e o início da próxima, no mesmo segmento.'
        echo
        "$work/lab"
        echo
        echo 'O ensaio inclui o custo de chamada pela ABI C. Os tempos não estimam FPS, causa das pausas ou desempenho no iPhone.'
    } | tee "$out/hybrid.md"
fi
