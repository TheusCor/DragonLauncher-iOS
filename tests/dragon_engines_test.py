"""Exercise the real P6 command with generated fixtures and no device data."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile

script = Path(__file__).resolve().parents[1] / "scripts" / "dragon_engines.py"


def fixture(index, renderer):
    # A produces 40 and 44 swaps/s, B produces 45 and 47. Deltas +5, +3.
    count = (40, 45, 47, 44)[index]
    step = 1000 / count
    sample = dict(seconds=1, swaps=count, intervals=count, dropped=0, p50_ms=step,
                  p95_ms=step, p99_ms=step, max_ms=step, over50=0, over100=0,
                  memory_mib=2000, thermal=0, cpu_pct=105, split_count=count,
                  present_ms=count, outside_ms=1000-count, max_present_ms=1,
                  max_outside_ms=step-1, present_stalls=0)
    return dict(schema=2, source="device", scenario="gameplay", revision="P4",
                renderer=renderer, samples=[sample.copy() for _ in range(120)])


def run(expected, change=None, confirm=True):
    reports = [fixture(i, r) for i, r in enumerate(("gl4es", "angle", "angle", "gl4es"))]
    if change:
        change(reports)
    paths = []
    for i, report in enumerate(reports):
        path = Path(folder) / f"PRIVATE_TEST{i}.json"
        path.write_text(json.dumps(report))
        paths.append(path)
    flags = ["--equivalent"] if confirm else []
    result = subprocess.run([sys.executable, script, *flags, *paths], text=True,
                            encoding="utf-8", capture_output=True)
    assert result.returncode == expected, (result.stdout, result.stderr)
    assert "PRIVATE_TEST" not in result.stdout + result.stderr
    if expected:
        assert not result.stdout
    return result.stdout


with tempfile.TemporaryDirectory() as folder:
    output = run(0)
    assert "| Mediana dos Δ | — | 4,00 |" in output
    assert "| Δ B − A | — | 3,00 |" in output
    run(1, confirm=False)
    run(1, lambda docs: docs.pop())
    run(1, lambda docs: docs[2].update(renderer="gl4es"))
    run(1, lambda docs: docs[2].update(renderer="unknown"))
    run(1, lambda docs: docs[0].update(revision="P8"))
    run(1, lambda docs: docs[0].update(scenario="steady"))
    run(1, lambda docs: docs[1].update(source="synthetic"))
    run(1, lambda docs: docs[0].update(samples=docs[3]["samples"]))
    run(1, lambda docs: docs[0]["samples"].pop())
    run(1, lambda docs: docs[0]["samples"][0].update(seconds=10))
    run(1, lambda docs: docs[0]["samples"][0].update(dropped=1))
    run(1, lambda docs: docs[0]["samples"][0].update(split_count=0, present_ms=0,
          outside_ms=0, max_present_ms=0, max_outside_ms=0))
    run(1, lambda docs: docs[0]["samples"][20].update(thermal=2))
    run(1, lambda docs: docs[0]["samples"][0].update(thermal=1))
    run(1, lambda docs: [row.update(thermal=1) for row in docs[1]["samples"][5:40]])
    run(2, lambda docs: docs[0].update(schema=42))
print("P6 · comparações de rotas e condições de recusa verificadas")
