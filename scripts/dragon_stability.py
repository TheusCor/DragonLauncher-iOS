"""Read-only analysis of a four-minute P9 run, optionally against P8."""
import argparse
from itertools import groupby
from pathlib import Path
import sys

from dragon_report import THERMAL, display, read_report, require, summarize


def bursts(rows):
    """Same segment and at most 250 ms from previous end to next start."""
    previous = None
    count = length = longest = 0
    for row in rows:
        for event in row["events"]:
            end = round(event["end_ms"] * 1e6)
            start = end - round(event["duration_ms"] * 1e6)
            joined = (previous is not None and previous[0] == row["segment"]
                      and start - previous[1] <= 250000000)
            length = length + 1 if joined else 1
            count += length == 2
            longest = max(longest, length)
            previous = (row["segment"], end)
        if row["dropped"] or row["events_dropped"]:
            previous = None
    return count, longest


def breakdown(events, title):
    measured = [e for e in events if e["thread_cpu_ms"] is not None]
    duration = sum(e["duration_ms"] for e in measured)
    cpu = sum(e["thread_cpu_ms"] for e in measured)
    ratio = cpu * 100 / duration if duration else None
    residual = max(0, duration - cpu) if duration else None
    return (f"| {title} | {len(measured)}/{len(events)} | {display(ratio)} | "
            f"{display(residual)} |")


def heat(rows):
    seconds = sum(r["seconds"] for r in rows)
    return [sum(r["seconds"] for r in rows if r["thermal"] == state) / seconds
            for state in range(len(THERMAL))]


def blocks(rows):
    return [(k, list(g)) for k, g in groupby(rows, key=lambda r: r["block"])]


def quality(doc, stats):
    rows = doc["samples"]
    if stats["kind"] != ("device", "gameplay"):
        return "simulação ou cenário diferente de partida"
    if not 240 <= stats["seconds"] <= 242:
        return "duração fora de 240–242 s"
    if (stats["thermal"] == 3 or stats["dropped"] or stats["lost"] or stats["coverage"] != 100
            or stats["timed"] != len(rows) or any(r["cpu_pct"] is None for r in rows)):
        return "estado crítico, perdas ou cobertura parcial"
    if doc["profile"] == "abba":
        parts = blocks(rows)
        if ([k for k, _ in parts] != [1, 2, 3, 4] or
                any(not 58 <= sum(r["seconds"] for r in part) <= 62 for _, part in parts)):
            return "blocos incompletos ou fora de ordem"
    return None


def comparison(doc, ref, equivalent):
    if not equivalent:
        return "confirme as condições externas com --equivalent"
    if ref["revision"] != "P8" or not doc["revision"].startswith("P9"):
        return "use a P9 como atual e a P8 como referência"
    if (doc["renderer"] == "unknown" or doc["renderer"] != ref["renderer"]
            or doc["profile"] != ref["profile"]):
        return "rota desconhecida ou perfil ou motor diferente"
    if doc["samples"] == ref["samples"]:
        return "amostras repetidas"
    for src in (doc, ref):
        reason = quality(src, summarize(src))
        if reason:
            return reason
    # Matching hot runs can describe the device under load, never causal gains.
    for (_, left), (_, right) in zip(blocks(doc["samples"]), blocks(ref["samples"])):
        if (left[0]["thermal"] != right[0]["thermal"] or left[-1]["thermal"] != right[-1]["thermal"]
                or any(abs(a-b) > .100001 for a, b in zip(heat(left), heat(right)))):
            return "condições térmicas diferentes entre blocos"
    return None


def render(doc, ref=None, equivalent=False):
    require(doc["schema"] == 3 and (ref is None or ref["schema"] == 3))
    stats = summarize(doc)
    rows = doc["samples"]
    reason = quality(doc, stats)
    error = comparison(doc, ref, equivalent) if ref else None
    lines = ["# Estabilidade · metas P9", "",
             f'{display(stats["seconds"])} s · {stats["renderer"]} · {stats["profile"]} · '
             f'{len(set(r["segment"] for r in rows))} segmentos com dados.',
             "Tempo por estado térmico · " + " · ".join(
                 f"{name} {display(fraction*100)}%" for name, fraction in zip(THERMAL, heat(rows))),
             f'Perdas de coleta {stats["dropped"]} · pausas sem detalhe {stats["lost"]}.']
    if any("paced_ms" in r for r in rows):
        timed = [r for r in rows if r.get("paced_ms") is not None]
        if timed:
            total = sum(r["paced_ms"] for r in timed)
            lines.append(f"Tempo cedido pelo limitador nas janelas medidas · {display(total)} ms "
                         f"({len(timed)}/{len(rows)} janelas).")
            lines.append("A soma por janela inclui quadros sem pausa. O restante das pausas pode "
                         "incluir tempo cedido. Não é possível atribuí-lo ao jogo ou descontar o total.")
        limits = sorted({r["cap_fps"] for r in rows if r.get("cap_fps") is not None})
        for cap in limits:
            duration = sum(r["seconds"] for r in rows if r.get("cap_fps") == cap)
            label = f"Limite {cap} FPS" if cap else "Sem limite do launcher"
            lines.append(f"{label} · {display(duration)} s de janelas.")
    if reason:
        lines.append(f"Metas inconclusivas por {reason}.")
    if error:
        lines.append(f"Comparação inconclusiva. Motivo — {error}.")
    baseline = summarize(ref) if ref and not error else None
    stats["total"] = stats["events"] + stats["lost"]
    if baseline:
        baseline["total"] = baseline["events"] + baseline["lost"]
    lines += ["", "| Indicador | Meta | Sessão | Resultado |" + (" P8 |" if baseline else ""),
              "|---|---:|---:|---|" + ("---:|" if baseline else "")]
    for title, goal, key, target in (
        ("FPS estimado", "≥ 45", "rate", lambda v: v >= 45),
        ("Pausas ≥ 50 ms em 4 min", "< 100", "total", lambda v: v < 100),
        ("Maior intervalo (ms)", "< 150", "maximum", lambda v: v < 150),
        ("CPU do processo (%)", "< 125", "cpu", lambda v: v < 125),
    ):
        actual = stats[key]
        status = "indeterminado" if reason or actual is None else ("atingida" if target(actual) else "fora da meta")
        lines.append(f"| {title} | {goal} | {display(actual)} | {status} |" +
                     (f" {display(baseline[key])} |" if baseline else ""))
    events = [e for r in rows for e in r["events"]]
    count, longest = bursts(rows)
    lines += ["", f"Rajadas observadas {count} · maior sequência {longest}. "
              "Uma rajada reúne pausas separadas por até 250 ms no mesmo segmento.",
              "", "| Duração | Com CPU / detalhes | CPU da thread no tempo medido (%) | Restante total (ms) |",
              "|---|---:|---:|---:|",
              breakdown([e for e in events if e["duration_ms"] < 100], "50 a <100 ms"),
              breakdown([e for e in events if e["duration_ms"] >= 100], "≥ 100 ms"), "",
              "A taxa estima chamadas de apresentação. A CPU do processo soma núcleos. "
              "O restante é tempo sem execução atribuída à thread de apresentação, "
              "que pode incluir espera ou escalonamento. Os dados não identificam a causa.",
              "Comparações são descritivas. Percurso, interrupções e aquecimento podem mudar os resultados."]
    if doc["profile"] == "abba" and stats["thermal"] >= 2:
        lines.append("Perfis A/B inconclusivos devido à carga térmica.")
    return "\n".join(lines), int(bool(reason or error))


def main():
    p = argparse.ArgumentParser(description="0 leitura válida, 1 inconclusiva, 2 erro")
    p.add_argument("capture", type=Path)
    p.add_argument("--baseline", type=Path)
    p.add_argument("--equivalent", action="store_true",
                   help="Mesmo aparelho, versão do jogo, mundo, percurso, pausas, mods, chunks, energia e ajustes.")
    args = p.parse_args()
    try:
        report, code = render(read_report(args.capture),
                              read_report(args.baseline) if args.baseline else None, args.equivalent)
        print(report)
        return code
    except (ValueError, TypeError, OverflowError, OSError, RecursionError, ZeroDivisionError):
        print("Relatório inválido ou incompatível.", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
