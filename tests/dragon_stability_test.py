"""Independent synthetic comparisons for the P9 stability report."""
from copy import deepcopy
import json
from pathlib import Path
import sys
from tempfile import TemporaryDirectory

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import dragon_stability as analysis


def capture(revision, rate):
    rows = [dict(seconds=1, swaps=rate, intervals=rate, dropped=0, p50_ms=20, p95_ms=20,
                 p99_ms=20, max_ms=20, over50=0, over100=0, memory_mib=None,
                 thermal=2, cpu_pct=110, split_count=rate, present_ms=rate, outside_ms=19*rate,
                 max_present_ms=1, max_outside_ms=19, present_stalls=0, block=i//60+1,
                 segment=1, events_dropped=0, events=[]) for i in range(240)]
    return dict(schema=3, source="device", scenario="gameplay", renderer="angle",
                profile="abba", revision=revision, samples=rows)


def pair(status, current, ref):
    text, code = analysis.render(current, ref, True)
    assert code == status
    assert ("| P8 |" in text) == (status == 0)


now, ref = capture("P9", 50), capture("P8", 49)
with TemporaryDirectory() as directory:
    f = Path(directory)/"run.json"
    f.write_text(json.dumps(now))
    report, code = analysis.render(analysis.read_report(f))
    assert code == 0 and report.count("atingida") == 4
    assert "A/B inconclusivos" in report

pair(0, now, ref)
assert analysis.render(now, ref)[1] == 1
pair(1, now, dict(now, revision="P8"))
pair(1, now, dict(ref, renderer="zink"))
pair(1, now, dict(ref, revision="P7"))
pair(1, now, dict(ref, samples=ref["samples"][:-1]))
for change in (dict(dropped=1), dict(events_dropped=1), dict(thermal=1), dict(thermal=3),
               dict(block=3), dict(cpu_pct=None), dict(split_count=42)):
    bad = deepcopy(ref)
    bad["samples"][0].update(change)
    pair(1, now, bad)
bad = deepcopy(ref)
for row in bad["samples"][10:18]:
    row["thermal"] = 0
pair(1, now, bad)
for row in bad["samples"]:
    row["cpu_pct"] = 125
    row["max_ms"] = 150
assert analysis.render(bad)[0].count("fora da meta") == 2
events = [dict(end_ms=end, duration_ms=50, thread_cpu_ms=40) for end in (50, 350, 650.000001)]
row = dict(segment=1, dropped=0, events_dropped=0, events=events)
assert analysis.bursts([row]) == (1, 2)
assert analysis.bursts([row, dict(row, segment=2)]) == (2, 2)
assert analysis.bursts([]) == (0, 0)
assert "80,00" in analysis.breakdown(events+[dict(thread_cpu_ms=None)], "CPU")
assert "indisponível" in analysis.breakdown([], "CPU")
paced = deepcopy(now)
for r in paced["samples"][:10]:
    r.update(cap_fps=45, paced_ms=1.2)
text, _ = analysis.render(paced)
assert "12,00 ms (10/240 janelas)" in text and "Limite 45 FPS · 10,00" in text
print("P9 · stability, CPU, bursts and thermal matching passed")
