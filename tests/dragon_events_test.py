from pathlib import Path
import sys, tempfile, json
sys.path.insert(0, str(Path(__file__).resolve().parents[1]/"scripts"))
from dragon_report import read_report, summarize
from dragon_correlate import render

event=dict(end_ms=500,duration_ms=120,present_ms=1,outside_ms=119,thread_cpu_ms=45)
row=dict(seconds=1,swaps=3,intervals=2,over50=1,over100=1,max_ms=120,thermal=1,
         dropped=0,split_count=2,present_stalls=0,present_ms=2,outside_ms=138,
         max_present_ms=1,max_outside_ms=119,cpu_pct=None,memory_mib=None,
         p50_ms=20,p95_ms=120,p99_ms=120,events=[event],block=0,segment=1,events_dropped=0)
doc=dict(schema=3,source="synthetic",revision="P8",renderer="gl4es",profile="adaptive",
         scenario="stutter",samples=[row])
with tempfile.TemporaryDirectory() as tmp:
    path=Path(tmp)/"capture.json"
    def parse(obj):
        path.write_text(json.dumps(obj))
        return read_report(path)
    assert summarize(parse(doc))["events"]==1
    assert "45.000" in render(parse(doc),[])
    assert summarize(parse(dict(doc,samples=[dict(row,events=[],events_dropped=1)])))["lost"]==1
    for bad in (dict(doc,profile="unknown"),dict(doc,samples=[row,row]),
                dict(doc,samples=[dict(row,events=[])]),
                *(dict(doc,samples=[dict(row,events=[dict(event,**update)])]) for update in
                  (dict(thread_cpu_ms=130),dict(end_ms=10),dict(outside_ms=118),dict(extra=1),dict(present_ms=None)))):
        try: parse(bad)
        except ValueError: continue
        raise AssertionError("invalid event accepted")
print("P8 telemetry and correlation passed")
