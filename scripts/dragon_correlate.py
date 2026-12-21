"""Local, read-only comparison of profiler intervals with independently timed traces."""
import argparse
from bisect import bisect_left
import csv
from itertools import accumulate
import math
from pathlib import Path
import re
import sys

from dragon_report import read_report, require, SOURCES

LABELS = {"gc": "GC", "chunk": "terreno", "mod": "mod", "driver": "driver"}
# Unified logging prints the completion line after the pause. Java 8 uses
# start time instead. Exclude concurrent GC phases and [Times: ...] trailers.
NUM = r"[0-9]{1,12}(?:[.,][0-9]{1,12})?"
UNIFIED = re.compile(r"\[(" + NUM + r")(ms|s)\](?:\[[^\]]{1,64}\])*\s*GC\(\d+\)\s+Pause\s+.*?\s(" + NUM + r")ms\s*$")
LEGACY = re.compile(r"^\s*(?:[0-9T:+.\-]+:\s+)?(" + NUM + r"):\s*\[(?:Full )?GC\b.*?,\s+(" + NUM + r")\s+secs\]\s*(?:\[Times:.*)?$")


def number(value):
    v = float(value.replace(",", "."))
    require(math.isfinite(v) and 0 <= v <= 2**53)
    return v


def gc_intervals(lines, origin):
    """Only recognize single-line, timestamped stop-the-world summaries."""
    require(origin is not None and math.isfinite(origin) and 0 <= origin <= 2**53)
    found = False
    for line in lines:
        match = UNIFIED.search(line)
        if match:
            end = number(match[1]) * (1 if match[2] == "ms" else 1000) - origin
            start = end - number(match[3])
        else:
            match = LEGACY.match(line)
            if not match:
                continue
            start = number(match[1]) * 1000 - origin
            end = start + number(match[2]) * 1000
        if end > start:
            found = True
            yield "gc", start, end
    require(found)


def markers(lines):
    rows = csv.reader(lines, strict=True)
    require(next(rows, None) == ["kind", "start_ms", "end_ms"])
    for row in rows:
        require(len(row) == 3 and row[0] in LABELS)
        begin, end = map(number, row[1:])
        require(begin < end)
        yield row[0], begin, end


def index_traces(entries):
    # Prefix maxima retain nested intervals. Queries use half-open [start, end).
    groups = {kind: [] for kind in LABELS}
    for kind, start, end in entries:
        groups[kind].append((start, end))
    index = {}
    for kind, spans in groups.items():
        if spans:
            starts, ends = zip(*sorted(spans))
            index[kind] = starts, list(accumulate(ends, max))
    return index


def overlaps(index, start, end):
    for kind, (starts, latest_end) in index.items():
        i = bisect_left(starts, end)
        if i and latest_end[i - 1] > start:
            yield LABELS[kind]


def render(doc, traces):
    require(doc["schema"] == 3)
    rows = doc["samples"]
    index = index_traces(traces)
    expected = sum(r["over50"] for r in rows)
    lost = sum(r["dropped"] for r in rows)
    events = [(r["segment"], e) for r in rows for e in r["events"]]
    lines = ["# Pausas de pelo menos 50 ms", "",
             f'{SOURCES[doc["source"]]} · {len(events)}/{expected} pausas detalhadas · {lost} perdas de coleta.',
             "Os tempos incluem o menu. Coincidência temporal não comprova a causa da pausa.",
             "O tempo dentro da apresentação não mede diretamente a GPU."]
    if not index:
        lines.append("Sem intervalos externos. A origem das pausas permanece indeterminada.")
    if events:
        lines += ["", "| Trecho | Fim (ms) | Duração (ms) | Apresentação (ms) | Fora (ms) | CPU da thread (ms) | Coincidências |",
                  "|---:|---:|---:|---:|---:|---:|---|"]
    for segment, event in events:
        end, duration = event["end_ms"], event["duration_ms"]
        hit = ", ".join(overlaps(index, end - duration, end)) or "indeterminado"
        split = ["—" if event[key] is None else f"{event[key]:.3f}"
                 for key in ("present_ms", "outside_ms")]
        cpu = "—" if event.get("thread_cpu_ms") is None else f"{event['thread_cpu_ms']:.3f}"
        lines.append(f"| {segment} | {end:.3f} | {duration:.3f} | {split[0]} | {split[1]} | {cpu} | {hit} |")
    return "\n".join(lines)


def bounded_lines(path):
    total = 0
    with path.open("rb") as stream:
        while True:
            data = stream.readline(65537)
            if not data:
                return
            total += len(data)
            require(len(data) <= 65536 and total <= 16 * 1024 * 1024)
            yield data.decode("utf-8")


def main():
    p = argparse.ArgumentParser(description="Cruza pausas do formato 3 com eventos externos no mesmo relógio.")
    p.add_argument("report", type=Path)
    p.add_argument("--gc", type=Path, help="Resumos de pausas GC Java 8 ou 17 em uma linha, com uptime.")
    p.add_argument("--origin-uptime-ms", type=float, help="Uptime da JVM em ms ao iniciar a captura. Obrigatório com --gc.")
    p.add_argument("--markers", type=Path, help="CSV kind,start_ms,end_ms relativo ao início, incluindo menus. Tipos gc,chunk,mod,driver.")
    args = p.parse_args()
    try:
        require((args.gc is None) == (args.origin_uptime_ms is None))
        doc = read_report(args.report)
        traces = []
        if args.gc:
            traces.extend(gc_intervals(bounded_lines(args.gc), args.origin_uptime_ms))
        if args.markers:
            traces.extend(markers(bounded_lines(args.markers)))
        print(render(doc, traces))
        return 0
    except (TypeError, ValueError, OverflowError, OSError, RecursionError, csv.Error):
        print("Confira o relatório de formato 3, os intervalos e a origem temporal do GC.", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
