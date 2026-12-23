"""Synthetic guide data. No Minecraft account or device data is used."""
from copy import deepcopy
from pathlib import Path
import json
import subprocess
import sys
from tempfile import TemporaryDirectory

scripts = Path(__file__).resolve().parents[1]/"scripts"
sys.path.insert(0, str(scripts))
import dragon_guided as g

def row(i):
    return dict(phase=1+i//60, window_end_ms=(i+1)*1000, probe=[],
                cap_fps=0, paced_ms=0, seconds=1, swaps=50, intervals=50,
                dropped=0, p50_ms=20, p95_ms=20, p99_ms=20, max_ms=20,
                over50=0, over100=0, memory_mib=2048, thermal=1, cpu_pct=96,
                split_count=50, present_ms=50, outside_ms=950, max_present_ms=1,
                max_outside_ms=19, present_stalls=0, block=0, segment=1,
                events_dropped=0, events=[])

rows = [row(i) for i in range(360)]
doc = dict(schema=3, source="synthetic", scenario="steady", renderer="angle",
           profile="adaptive", revision="P10", samples=rows)
assert "Sem amostras" in g.render(doc)
rows[59].update(over50=1, max_ms=100, over100=1, p99_ms=100, max_outside_ms=99,
                outside_ms=1030, events=[dict(end_ms=59990, duration_ms=100,
                present_ms=1, outside_ms=99, thread_cpu_ms=90, paced_ms=5)])
assert "5,00 ms em 1" in g.render(doc)
# Two hits in one stall, GC repeated, sample delivered after the phase changed.
rows[59]["probe"] = [[59830, 0, -1, 1048576, 4, 8]]
rows[60]["probe"] = [[59890, 5, -1, 1048576, 5, 12], [59940, 1, 2, 1048576, 5, 12],
                     [59990, 0, 2, 1048576, 5, 12], [60001, 0, 0, -1, -1, -1]]
groups, discarded = g.align(rows)
assert not discarded and len(groups[0])==4 and len(groups[1])==1
assert g.rates(groups[0], 1, 1)==[(2,2),(0,2)]
assert g.rates(groups[0], 2, 2)==[(1,1),(1,1)]
assert g.rates(groups[0], 1, 4)==[(1,2),(0,2)]
assert g.gc_deltas(groups[0])==(1,4)
assert g.gc_deltas(groups[1])==(None,None)
text = g.render(doc)
assert "| Parado | Carregar chunks | 2/2" in text
assert "observada 1/1" in text and "parcial" not in text
assert "parcial" in g.render(dict(doc, samples=rows[:60]))
bad = deepcopy(rows[:61])
bad[60]["probe"].append(bad[60]["probe"][-1])
assert g.align(bad)[1]==1
bad[60]["segment"]=2
assert g.align(bad)[1]==4
assert g.gc_deltas([(1,0,None,[1,0,0,4,1,1]),(2,0,None,[2,0,0,8,3,6])])==(None,None)
with TemporaryDirectory() as folder:
    path=Path(folder)/"sample.json"
    path.write_text(json.dumps(doc))
    cmd=[sys.executable, str(scripts/"dragon_guided.py"), str(path)]
    run=subprocess.run(cmd, capture_output=True, text=True)
    assert run.returncode==0 and text in run.stdout, run.stderr
    path.write_text('{"private": "SECRET"}')
    run=subprocess.run(cmd, capture_output=True, text=True)
    assert run.returncode==2 and "SECRET" not in run.stderr
print("P10 guide phases, stack timing, GC, segment isolation, coverage and CLI passed")
