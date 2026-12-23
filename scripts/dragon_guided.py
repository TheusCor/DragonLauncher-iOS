"""Correlate sampled Java stacks and slow frames locally, without printing input identifiers."""
import argparse
from bisect import bisect_right
from itertools import groupby
from pathlib import Path
import sys

from dragon_report import read_report, require, summarize, THERMAL, SOURCES

PHASES = ("Parado", "Girar câmera", "Caminho conhecido", "Explorar", "Voltar", "Habilidades ou ações")
KINDS = ("Carregar chunks", "Gerar terreno", "Reconstruir cenário", "Entidades",
         "Iluminação", "Mods", "Driver gráfico", "Tick")


def fmt(value):
    return "—" if value is None else f"{value:.2f}".replace(".", ",")


def ratio(n, d):
    return f"{n}/{d} ({fmt(100*n/d)}%)" if d else "—"


def align(rows):
    # Probe I/O can deliver a point several rows late. Correlate by its own
    # timestamp, not by its enclosing JSON row or the order of delivery.
    groups = [[] for _ in PHASES]
    discarded = 0
    for segment, it in groupby(rows, key=lambda r: r["segment"]):
        part = list(it)
        ends = [r["window_end_ms"] for r in part]
        require(all(a < b for a, b in zip(ends, ends[1:])))
        first = ends[0] - 1000*part[0]["seconds"]
        events = [e for row in part for e in row["events"]]
        starts = [e["end_ms"] - e["duration_ms"] for e in events]
        seen = set()
        for row in part:
            for point in row["probe"]:
                stamp = point[0]
                if stamp in seen or stamp < first or stamp > ends[-1]:
                    discarded += 1
                    continue
                seen.add(stamp)
                # Assign exact boundaries to the next phase except the final endpoint.
                i = min(bisect_right(ends, stamp), len(ends)-1)
                j = bisect_right(starts, stamp)-1
                event = (segment, j) if j >= 0 and stamp < events[j]["end_ms"] else None
                groups[part[i]["phase"]-1].append((segment, i, event, point))
    for points in groups:
        points.sort(key=lambda item: (item[0], item[3][0]))
    return groups, discarded


def gc_deltas(points):
    # GC values are cumulative, often unchanged for a series of samples.
    # Never charge the first observation or a menu/phase gap as a GC.
    count = elapsed = pairs = 0
    prev = None
    for segment, _, _, point in points:
        n, ms = point[4:]
        if n < 0 or ms < 0:
            prev = None
            continue
        if prev and prev[0] == segment and n >= prev[1] and ms >= prev[2]:
            count += n - prev[1]
            elapsed += ms - prev[2]
            pairs += 1
        prev = segment, n, ms
    return (count, elapsed) if pairs else (None, None)


def rates(points, thread, bit):
    counts = [0, 0]
    valid = [0, 0]
    for _, _, event, p in points:
        mask = p[thread]
        if mask < 0:
            continue
        i = int(event is None)
        valid[i] += 1
        counts[i] += int(bool(mask & bit))
    return list(zip(counts, valid))


def render(doc):
    rows = doc["samples"]
    require(doc["schema"] == 3 and all(1 <= r.get("phase", 0) <= 6 and
            "window_end_ms" in r and "probe" in r for r in rows))
    require(all(a["phase"] <= b["phase"] for a, b in zip(rows, rows[1:])))
    result = summarize(doc)
    groups, discarded = align(rows)
    total = [point for g in groups for point in g]
    coverage = {(s, i) for s, i, _, _ in total}
    hits = {e for _, _, e, p in total if e is not None and max(p[1:3]) >= 0}
    lines = ["# Dragon · teste guiado", "",
             f'{SOURCES[doc["source"]]} · {result["renderer"]} · {fmt(result["seconds"])} s',
             f'Perdas de coleta {result["dropped"]} · pausas sem detalhe {result["lost"]} · '
             f'cobertura da apresentação {fmt(result["coverage"])}%',
             f'Janelas com sonda {ratio(len(coverage), len(rows))} · amostras {len(total)} · '
             f'duplicadas ou fora do segmento {discarded}.',
             f'Pausas detalhadas com pilha observada {ratio(len(hits), result["events"])}.',
             "", "| Etapa | s | FPS est. | ≥50 ms | ≥100 ms | Pico ms | CPU % | Pico MiB | Pior térmico |",
             "|---|---:|---:|---:|---:|---:|---:|---:|---|"]
    incomplete = False
    jvm = []
    for i, title in enumerate(PHASES):
        phase = [r for r in rows if r["phase"] == i+1]
        if not phase:
            incomplete = True
            lines.append(f"| {title} | — | — | — | — | — | — | — | — |")
            continue
        s = summarize(dict(doc, samples=phase))
        incomplete |= not (57 <= s["seconds"] <= 63)
        lines.append(f'| {title} | {fmt(s["seconds"])} | {fmt(s["rate"])} | '
                     f'{s["events"]+s["lost"]} | {fmt(s["long"])} | {fmt(s["maximum"])} | '
                     f'{fmt(s["cpu"])} | {fmt(s["memory"])} | {THERMAL[s["thermal"]]} |')
        points = groups[i]
        heap = [p[3]/1048576 for _, _, _, p in points if p[3] >= 0]
        n, ms = gc_deltas(points)
        jvm.append(f"| {title} | {len(points)} | {fmt(max(heap, default=None))} | {fmt(n)} | {fmt(ms)} |")
    if incomplete or result["dropped"] or result["lost"] or result["coverage"] != 100:
        lines += ["", "Sessão parcial ou irregular. Evite comparar totais entre etapas."]
    lines += ["", "As etapas seguem as instruções do guia. O percurso efetivo depende do jogador. "
              "A RAM mede o processo inteiro. FPS estimado pela taxa de chamadas de apresentação."]
    if not total:
        return "\n".join(lines + ["", "Sem amostras da sonda. Atividade da JVM indeterminada."])
    lines += ["", "## Memória Java", "", "| Etapa | Amostras | Pico heap MiB | Coletas GC | Tempo GC ms |",
              "|---|---:|---:|---:|---:|"] + jvm
    lines += ["", "GC mostra variações dos contadores disponíveis dentro de cada segmento e etapa. "
              "Uma leitura pode se repetir. O tempo acumulado não localiza pausas individuais.",
              "", "## Pilhas amostradas", "",
              "| Atividade | Cliente na pausa | Cliente fora | Servidor na pausa | Servidor fora |",
              "|---|---:|---:|---:|---:|"]
    for index, label in enumerate(KINDS):
        cells = [ratio(n, d) for t in (1, 2) for n, d in rates(total, t, 1 << index)]
        lines.append("| " + label + " | " + " | ".join(cells) + " |")
    paced=[e["paced_ms"] for r in rows for e in r["events"] if e.get("paced_ms") is not None]
    if paced:
        lines += ["",f"Espera do limitador dentro das pausas · {fmt(sum(paced))} ms em {len(paced)} intervalos com medição. Inclui atraso de agendamento."]
    lines += ["", "## Terreno por etapa", "",
              "| Etapa | Operação | Cliente na pausa | Cliente fora | Servidor na pausa | Servidor fora |",
              "|---|---|---:|---:|---:|---:|"]
    for title, points in zip(PHASES, groups):
        if not points:
            continue
        for index, label in enumerate(KINDS[:3]):
            cells = [ratio(n, d) for t in (1, 2) for n, d in rates(points, t, 1 << index)]
            lines.append(f"| {title} | {label} | " + " | ".join(cells) + " |")
    lines += ["", "Proporções por amostra com pilha disponível, dentro e fora dos intervalos registrados "
              "de pelo menos 50 ms. Uma pilha pode ter várias categorias. Traço indica dado indisponível. "
              "Amostragem pode perder trabalho curto e alterar o desempenho. Coincidência não comprova causa."]
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description="Analisa uma sessão guiada de seis minutos.")
    parser.add_argument("capture", type=Path)
    args = parser.parse_args()
    try:
        print(render(read_report(args.capture)))
        return 0
    except (ValueError, KeyError, OSError, TypeError, RecursionError, OverflowError):
        print("Arquivo inválido ou sessão sem roteiro guiado.", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
