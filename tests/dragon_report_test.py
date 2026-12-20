"""Exercise the reporting CLI, including error and comparison exit codes."""
import json
from pathlib import Path
import subprocess
import sys
import tempfile

script = Path(__file__).resolve().parents[1] / "scripts" / "dragon_report.py"
sample = dict(seconds=1.0, swaps=60, intervals=59, dropped=0, p50_ms=17, p95_ms=18,
              p99_ms=21, max_ms=21.1, over50=0, over100=0, memory_mib=None, thermal=0, cpu_pct=None)


def report(**updates):
    return dict(schema=1, source="synthetic", scenario="steady", revision="P1",
                samples=[dict(sample, **updates) for _ in range(30)])


def split_report(**updates):
    fields = dict(split_count=59, present_ms=118, outside_ms=885, max_present_ms=3,
                  max_outside_ms=19, present_stalls=0)
    fields.update(updates)
    return dict(report(**fields), schema=2, renderer="angle")


def run(status, *args):
    result = subprocess.run([sys.executable, str(script), str(current), *args],
                            text=True, encoding="utf-8", capture_output=True)
    assert result.returncode == status, (result.returncode, result.stdout, result.stderr)
    assert "PRIVATE_TEST" not in result.stdout + result.stderr
    assert "Traceback" not in result.stderr
    return result.stdout


def save(obj, path=None):
    (path or current).write_text(json.dumps(obj), encoding="utf-8")


with tempfile.TemporaryDirectory() as folder:
    current, ref, summary = (Path(folder) / name for name in ("a.json", "b.json", "resumo.md"))
    compare = ["--baseline", ref]
    save(report(), ref)
    save(report())
    assert "simulação sintética" in run(0)
    assert "Nenhum limiar" in run(0, *compare)
    save(report(swaps=54, intervals=54))
    assert "queda" in run(1, *compare)
    save(report(p95_ms=22, p99_ms=30, max_ms=29.6))
    assert "p95" in run(1, *compare)
    save(report(over50=1, over100=1, max_ms=115))
    run(1, *compare, "--output", summary)
    assert "Possível regressão" in summary.read_text(encoding="utf-8")
    save(dict(report(over50=1, max_ms=75), scenario="stutter"))
    assert "50 ms" in run(0)
    run(2, *compare)
    save(report(dropped=1))
    assert "perdas" in run(0)
    run(2, *compare)
    save(report(seconds=2))
    run(2, *compare)
    save(report(swaps=0, intervals=0, p50_ms=0, p95_ms=0, p99_ms=0, max_ms=0))
    assert "Sem intervalos" in run(0)
    run(2, *compare)
    device = dict(report(cpu_pct=140, memory_mib=1025.7, thermal=2), source="device", scenario="gameplay")
    save(device)
    text = run(0)
    assert "140,00" in text and "1025,70" in text and "sério" in text
    run(2, *compare)
    save(device, ref)
    run(0, *compare)
    run(2, *compare, "--output", ref)
    run(2, "--output", current)
    run(0, *compare)
    device["samples"] = device["samples"][:9]
    save(device)
    save(device, ref)
    run(2, *compare)
    save(report(), ref)
    save(split_report())
    text = run(0, *compare)
    assert "métricas comuns" in text and "angle | indisponível" in text
    assert "Cobertura (%) | 100,00" in text and "Média fora do swap (ms) | 15,00" in text
    assert "Pico dentro do swap (ms) | 3,00" in text and "não isolam GPU" in text
    save(split_report(), ref)
    save(report(swaps=54, intervals=54))
    assert "queda" in run(1, *compare)
    varied = dict(split_report(), renderer="zink")
    varied["samples"][0].update(split_count=1, present_ms=60, outside_ms=10,
                                max_present_ms=60, max_outside_ms=10, max_ms=70, present_stalls=1, over50=1)
    save(varied)
    text = run(0, *compare)
    assert "Média dentro do swap (ms) | 2,03" in text and "Cobertura parcial" in text
    assert "Renderizadores diferentes" in text and "Chamadas de swap ≥ 50 ms | 1 | 0" in text
    save(split_report(split_count=0, present_ms=0, outside_ms=0, max_present_ms=0, max_outside_ms=0))
    text = run(0)
    assert "Cobertura (%) | 0,00" in text and "Pico fora do swap (ms) | indisponível" in text
    for renderer in ("gl4es", "mobileglues", "unknown"):
        save(dict(split_report(), renderer=renderer))
        assert renderer in run(0)
    for obj in (dict(report(), schema=2), dict(split_report(), renderer="PRIVATE_TEST"),
                dict(split_report(), schema=3), dict(report(), renderer="angle"),
                split_report(split_count=60), split_report(split_count=0), split_report(split_count=3.1),
                split_report(present_stalls=1), split_report(max_outside_ms=42), split_report(outside_ms=9999),
                split_report(present_ms=-1), split_report(max_present_ms=float("inf"))):
        save(obj)
        run(2)
    for obj in (dict(report(), samples=[]), dict(report(), samples=[sample]*1801),
                dict(report(), revision="PRIVATE_TEST\n#"), dict(report(), source="PRIVATE_TEST"),
                dict(report(), scenario=[]), dict(report(), schema=True), dict(report(), username="PRIVATE_TEST"),
                report(swaps=True), report(thermal=4), report(dropped=-1), report(over100=1),
                report(seconds=0), report(p50_ms=19), report(cpu_pct=float("nan")),
                report(memory_mib=float("inf")), report(intervals=61), report(intervals=0),
                report(unknown="PRIVATE_TEST")):
        save(obj)
        run(2)
    for bad in (b"{", b"\xff", b'{"schema":1,"schema":1}', b" " * (2 * 1024 * 1024 + 1)):
        current.write_bytes(bad)
        run(2)

print("Dragon Reports — análise, comparação, privacidade e validação aprovadas")
