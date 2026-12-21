"""Use synthetic traces only. Ensure absolute paths, free labels and logs stay private."""
from pathlib import Path
import sys
from io import StringIO
from contextlib import redirect_stderr, redirect_stdout
from tempfile import TemporaryDirectory
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "scripts"))
import dragon_correlate as c

traces = list(c.gc_intervals([
    "2026-12-03T10:22:18.000-0300: 50.000: [GC (Allocation Failure) 60K->1K(90K), 0.010 secs]",
    "50.040: [Full GC (System.gc()) [PSYoungGen: 1K->0K(2K), 0.001 secs] 60K->1K(90K), 0.020 secs] [Times: user=0.01 sys=0.01, real=0.02 secs]",
    "[50.080s][info][gc] GC(20) Pause Young (Normal) PRIVATE 5.5ms",
    "[50.120s][info][gc] GC(20) Concurrent Mark 90ms",
    "[50200ms][info][gc] GC(21) Pause Full (System.gc()) 12,000ms"
], 50000))
assert traces == [("gc", 0, 10), ("gc", 40, 60), ("gc", 74.5, 80), ("gc", 188, 200)]
items = c.markers(["kind,start_ms,end_ms", "mod,1,600", "mod,20,30", "driver,80,100", "chunk,100,105"])
index = c.index_traces(traces + list(items))
assert list(c.overlaps(index, 80, 100)) == ["mod", "driver"]
assert list(c.overlaps(index, 200, 250)) == ["mod"]
assert list(c.overlaps(index, 600, 800)) == []
for invalid in [c.markers(["kind,start_ms,end_ms", "PRIVATE,1,2"]),
                c.markers(["kind,start_ms,end_ms", "mod,nan,2"]),
                c.markers(["kind,start_ms,end_ms", "chunk,100,100"]),
                c.gc_intervals(["unrelated"], 100), c.gc_intervals([], float("inf"))]:
    try:
        list(invalid)
        raise AssertionError("invalid trace accepted")
    except ValueError:
        pass

row = dict(segment=2, dropped=1, over50=2, events=[
    dict(end_ms=110, duration_ms=60, present_ms=1, outside_ms=59),
    dict(end_ms=900, duration_ms=70, present_ms=None, outside_ms=None)])
doc = dict(schema=3, source="synthetic", samples=[row])
assert "Sem intervalos externos" in c.render(doc, [])
assert "indeterminado" in c.render(doc, traces)
with TemporaryDirectory() as folder:
    log = Path(folder) / "PRIVATE.log"
    log.write_text("[50.080s][info][gc] GC(20) Pause Young PRIVATE 5.5ms\n")
    for extra, status in [([], 2), (["--origin-uptime-ms", "50000"], 0)]:
        output = StringIO()
        args = ["dragon_correlate", "a.json", "--gc", str(log), *extra]
        with patch.object(c, "read_report", return_value=doc), patch.object(sys, "argv", args), \
             redirect_stdout(output), redirect_stderr(output):
            assert c.main() == status
        assert "PRIVATE" not in output.getvalue()
        if status == 0:
            assert "59.000 | — | GC |" in output.getvalue()
print("Dragon offline correlation passed")
