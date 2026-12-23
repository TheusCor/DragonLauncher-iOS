"""Analisa a cadência das chamadas de swap. Uso e códigos de saída em --help."""
import argparse
import json
import math
from pathlib import Path
import re
from statistics import median
import sys

LIMIT = 16 * 1024 * 1024
SOURCES = {"synthetic": "simulação sintética", "device": "dispositivo"}
SCENARIOS = {"gameplay": "partida", "steady": "ritmo constante", "stutter": "pausas"}
THERMAL = ("nominal", "moderado", "sério", "crítico")
COUNTS = ("swaps", "intervals", "dropped", "over50", "over100", "thermal")
TIMES = ("p50_ms", "p95_ms", "p99_ms", "max_ms")
FIELDS = set(COUNTS + TIMES + ("seconds", "memory_mib", "cpu_pct"))
RENDERERS = {"gl4es", "mobileglues", "angle", "zink", "unknown"}
SPLIT_COUNTS = ("split_count", "present_stalls")
SPLIT_TIMES = ("present_ms", "outside_ms", "max_present_ms", "max_outside_ms")


def require(condition):
    if not condition:
        raise ValueError("Formato inválido")


def unique(pairs):
    obj = dict(pairs)
    require(len(obj) == len(pairs))
    return obj


def read_report(path):
    with path.open("rb") as stream:
        data = stream.read(LIMIT + 1)
    require(len(data) <= LIMIT)
    doc = json.loads(data.decode("utf-8"), object_pairs_hook=unique)
    require(isinstance(doc, dict) and type(doc.get("schema")) is int and doc["schema"] in (1, 2, 3))
    keys = {"schema", "source", "scenario", "revision", "samples"}
    fields = FIELDS
    if doc["schema"] >= 2:
        keys.add("renderer")
        require(doc.get("renderer") in RENDERERS)
        fields = fields.union(SPLIT_COUNTS, SPLIT_TIMES)
    if doc["schema"] == 3:
        keys.add("profile")
        require(doc.get("profile") in ("adaptive", "eco", "standard", "abba"))
        fields = fields.union(("segment", "events", "events_dropped", "block"))
    require(doc.keys() == keys)
    require(doc["source"] in SOURCES and doc["scenario"] in SCENARIOS)
    require(re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]{0,63}", doc["revision"]))
    samples = doc["samples"]
    require(isinstance(samples, list) and 1 <= len(samples) <= 1800)
    if doc["schema"] == 3 and isinstance(samples[0], dict) and "cap_fps" in samples[0]:
        fields = fields.union(("cap_fps", "paced_ms"))
    if doc["schema"] == 3 and isinstance(samples[0], dict) and "phase" in samples[0]:
        fields = fields.union(("phase", "probe", "window_end_ms"))
    last_window = -1
    last_end = last_segment = 0
    for row in samples:
        require(isinstance(row, dict) and row.keys() == fields)
        for key, value in row.items():
            if key in ("events","probe"):
                continue
            if key in ("cpu_pct", "memory_mib") and value is None:
                continue
            require(type(value) in (int, float) and math.isfinite(value) and 0 <= value <= 2**53)
            if key in COUNTS or key in SPLIT_COUNTS:
                require(type(value) is int)
        require(1e-9 <= row["seconds"] <= 86400 and row["thermal"] < len(THERMAL))
        require(row["over100"] <= row["over50"] <= row["intervals"] <= row["swaps"])
        require(row["p50_ms"] <= row["p95_ms"] <= row["p99_ms"] <= row["max_ms"] + 1)
        if not row["intervals"]:
            require(all(row[k] == 0 for k in TIMES))
        if doc["schema"] == 3:
            segment, lost, events = row["segment"], row["events_dropped"], row["events"]
            require(type(segment) is int and segment >= max(1, last_segment))
            last_segment = segment
            if "phase" in fields:
                require(type(row["phase"]) is int and 0 <= row["phase"] <= 6)
                require(row["window_end_ms"] > last_window)
                last_window = row["window_end_ms"]
                require(isinstance(row["probe"],list) and len(row["probe"]) <= 128)
                require(row["phase"] or not row["probe"])
                for point in row["probe"]:
                    require(isinstance(point,list) and len(point)==6)
                    require(type(point[0]) in (int,float) and 0 <= point[0] <= last_window+2)
                    require(all(type(x) is int and -1 <= x <= 255 for x in point[1:3]))
                    require(all(type(x) is int and -1 <= x <= 2**53 for x in point[3:]))
            if "cap_fps" in fields:
                require(type(row["cap_fps"]) is int and row["cap_fps"] in (0, 30, 45))
            require(type(row["block"]) is int and (1 <= row["block"] <= 4 if doc["profile"] == "abba" else row["block"] == 0))
            require(type(lost) is int and isinstance(events, list) and len(events) <= 32)
            require(len(events) + lost == row["over50"])
            severe = 0
            for ev in events:
                keys={"end_ms","duration_ms","present_ms","outside_ms","thread_cpu_ms"}
                require(isinstance(ev,dict) and ev.keys() in (keys,keys | {"paced_ms"}))
                if ev.get("paced_ms") is not None:
                    require(ev["outside_ms"] is not None and ev["paced_ms"] <= ev["outside_ms"]+1e-6)
                for k, v in ev.items():
                    if k not in ("end_ms", "duration_ms") and v is None:
                        continue
                    require(type(v) in (float, int) and math.isfinite(v) and 0 <= v <= 1e12)
                end, duration = ev["end_ms"], ev["duration_ms"]
                require(50 <= duration <= row["max_ms"] + 1e-6 and end - duration >= last_end - 1e-6)
                last_end = end
                severe += duration >= 100
                a, b = ev["present_ms"], ev["outside_ms"]
                require((a is None) == (b is None))
                if a is not None:
                    require(abs(a + b - duration) < 1e-6 and a <= row["max_present_ms"] + 1e-6 and b <= row["max_outside_ms"] + 1e-6)
                require(ev["thread_cpu_ms"] is None or ev["thread_cpu_ms"] <= duration + 1e-6)
            require(severe <= row["over100"] <= severe + lost)
        if doc["schema"] >= 2:
            n = row["split_count"]
            require(n <= row["intervals"] and row["present_stalls"] <= min(n, row["over50"]))
            if not n:
                require(all(row[k] == 0 for k in SPLIT_TIMES))
                continue
            # Allow for rounding when summing submillisecond components.
            for key in ("present_ms", "outside_ms"):
                peak = row["max_" + key]
                require(peak <= row["max_ms"] + 1e-6 and peak <= row[key] + 1e-6)
                require(row[key] <= n * (peak + 1e-6))
            require(row["present_ms"] + row["outside_ms"] <= n * (row["max_ms"] + 2e-6))
            if row["present_stalls"]:
                require(row["max_present_ms"] >= 50 and row["present_ms"] >= 50 * row["present_stalls"])
    return doc


def summarize(doc):
    rows = doc["samples"]
    timed = [r for r in rows if r["intervals"]]
    cpu = [r for r in rows if r["cpu_pct"] is not None]

    def total(field):
        return sum(r[field] for r in rows)

    seconds = total("seconds")
    result = dict(
        kind=(doc["source"], doc["scenario"]), count=len(rows), seconds=seconds,
        timed=len(timed), intervals=total("intervals"), dropped=total("dropped"), thermal=max(r["thermal"] for r in rows),
        rate=total("swaps") / seconds if total("swaps") else None,
        pauses=total("over50") / seconds if timed else None, long=total("over100") if timed else None,
        cpu=sum(r["cpu_pct"] * r["seconds"] for r in cpu) / sum(r["seconds"] for r in cpu) if cpu else None,
        memory=max((r["memory_mib"] for r in rows if r["memory_mib"] is not None), default=None),
        maximum=max(r["max_ms"] for r in timed) if timed else None,
        **{k: median(r[k] for r in timed) if timed else None for k in TIMES[:3]}
    )
    if doc["schema"] >= 2:
        count, intervals = total("split_count"), result["intervals"]
        result.update(renderer=doc["renderer"], split_count=count,
                      coverage=count * 100 / intervals if intervals else None,
                      present_stalls=total("present_stalls") if count else None)
        for key in ("present_ms", "outside_ms"):
            result[key] = total(key) / count if count else None
            result["max_" + key] = max(r["max_" + key] for r in rows) if count else None
    if doc["schema"] == 3:
        if all("paced_ms" in row for row in rows):
            result.update(paced_ms=total("paced_ms"))
        result.update(profile=doc["profile"], events=total("over50")-total("events_dropped"), lost=total("events_dropped"))
    return result


def compare(now, ref):
    require(now["kind"] == ref["kind"])
    require(abs(now["seconds"] - ref["seconds"]) <= 0.1 * ref["seconds"])
    for capture in (now, ref):
        require(not capture["dropped"] and capture["timed"])
        if capture["kind"][0] == "device":
            require(capture["timed"] >= 10)
    flags = []
    if now["rate"] <= 0.90 * ref["rate"]:
        flags.append("queda de pelo menos 10% na taxa de swaps")
    if now["p95_ms"] >= max(ref["p95_ms"] + 2, ref["p95_ms"] * 1.20):
        flags.append("aumento de pelo menos 20% e 2 ms na mediana dos p95")
    if now["pauses"] >= ref["pauses"] + 0.5:
        flags.append("aumento de pelo menos 0,5 intervalo longo por segundo")
    return flags


def display(value):
    return "indisponível" if value is None else f"{value:.2f}".replace(".", ",")


def render(now, ref=None):
    source, scenario = now["kind"]
    lines = ["# Dragon Launcher · Desempenho", "", f"Origem — {SOURCES[source]} · {SCENARIOS[scenario]}",
             "", "| Métrica | Atual |" + (" Referência |" if ref else ""),
             "|---|---:|" + ("---:|" if ref else "")]
    for key, title in (("seconds", "Duração (s)"), ("count", "Janelas"), ("timed", "Janelas com intervalos"),
                       ("rate", "Swaps por segundo"), ("p50_ms", "Mediana dos p50 (ms)"),
                       ("p95_ms", "Mediana dos p95 (ms)"), ("p99_ms", "Mediana dos p99 (ms)"),
                       ("maximum", "Maior intervalo (ms)"), ("pauses", "Intervalos ≥ 50 ms por segundo"),
                       ("long", "Total de intervalos ≥ 100 ms"), ("dropped", "Amostras perdidas"),
                       ("memory", "Pico de memória observado (MiB)"), ("cpu", "CPU média do processo (%)"),
                       ("thermal", "Pior estado térmico")):
        values = [s[key] for s in (now, ref) if s]
        cells = [THERMAL[v] if key == "thermal" else str(v) if type(v) is int else display(v) for v in values]
        lines.append(f"| {title} | " + " | ".join(cells) + " |")
    lines += ["", "Os percentis são calculados por janela com intervalos. A tabela mostra a mediana "
              "de cada percentil. A taxa inclui janelas vazias e mede chamadas de swap. "
              "A apresentação na tela pode diferir. A CPU pode ultrapassar 100% com vários núcleos.", ""]
    captures = [now, ref] if ref else [now]
    if any("renderer" in c for c in captures):
        lines += ["## Tempo por intervalo", "", "| Métrica | Atual |" + (" Referência |" if ref else ""),
                  "|---|---:|" + ("---:|" if ref else "")]
        for key, title in (("renderer", "Renderizador informado"), ("intervals", "Intervalos registrados"),
                           ("split_count", "Intervalos decompostos"), ("coverage", "Cobertura (%)"),
                           ("present_ms", "Média dentro do swap (ms)"), ("outside_ms", "Média fora do swap (ms)"),
                           ("max_present_ms", "Pico dentro do swap (ms)"), ("max_outside_ms", "Pico fora do swap (ms)"),
                           ("present_stalls", "Chamadas de swap ≥ 50 ms")):
            values = [c.get(key) for c in captures]
            cells = [str(v) if v is not None and key in ("renderer", "split_count", "intervals", "present_stalls") else display(v) for v in values]
            lines.append(f"| {title} | " + " | ".join(cells) + " |")
        lines += ["", "A cobertura usa os intervalos registrados. As médias usam apenas os intervalos "
                  "decompostos. O tempo dentro de `br_swap_buffers` pode incluir espera. O tempo fora vai "
                  "do retorno anterior até a próxima entrada. Esses sinais não isolam GPU, Java ou mods. "
                  "Os picos podem ocorrer em quadros diferentes.", ""]
        if any("renderer" in c and c["split_count"] < c["intervals"] for c in captures):
            lines.append("Cobertura parcial. Os intervalos sem decomposição ficam fora das médias e dos picos.")
        if ref and "renderer" not in (now.keys() & ref.keys()):
            lines.append("Uma captura usa o formato anterior. A comparação considera só as métricas comuns.")
        elif ref and now["renderer"] != ref["renderer"]:
            lines.append("Renderizadores diferentes. Confirme que as demais condições foram mantidas.")
    if source == "synthetic":
        lines.append("Ensaio de software com tempos simulados. Não mede o desempenho do iPhone.")
    if not now["timed"]:
        lines.append("Sem intervalos válidos. Confira a captura e a rota de swap do renderizador.")
    if now["dropped"]:
        lines.append("Houve perdas na medição. Repita a captura antes de comparar.")
    if now["thermal"] >= 2:
        lines.append("O estado térmico chegou a sério ou crítico. Compare com uma sessão em condições frias.")
    if now["pauses"]:
        lines.append("Há intervalos de pelo menos 50 ms. Investigue a coincidência com atividade da JVM, "
                     "carregamento de terreno e sincronização gráfica. O relatório isolado não identifica a causa.")
    if "paced_ms" in now:
        lines.append(f"Espera medida do limite térmico · {now['paced_ms']/1000:.3f} s.")
    if "profile" in now:
        lines.append(f"Monitor {now['profile']} · {now['events']} pausas detalhadas · {now['lost']} sem detalhe.")
    if ref is None:
        lines.append("Sem referência. Nenhuma conclusão sobre regressão.")
        return "\n".join(lines) + "\n", 0
    flags = compare(now, ref)
    lines += ["", "## Comparação", "", "Use o mesmo aparelho, versão do jogo, mundo, percurso, mods, "
              "ajustes e condições térmicas. A equivalência depende de confirmação externa.", ""]
    if flags:
        lines += ["Possível regressão detectada.", ""] + [f"- {flag}." for flag in flags]
    else:
        lines.append("Nenhum limiar de regressão foi atingido.")
    return "\n".join(lines) + "\n", int(bool(flags))


def main():
    parser = argparse.ArgumentParser(description="Analisa relatório Dragon. Saídas 0 sucesso, 1 possível regressão, 2 erro.")
    parser.add_argument("report", type=Path, help="JSON atual")
    parser.add_argument("--baseline", type=Path, help="JSON de referência em condições equivalentes")
    parser.add_argument("--output", type=Path, help="Destino Markdown")
    args = parser.parse_args()
    try:
        now = summarize(read_report(args.report))
        ref = summarize(read_report(args.baseline)) if args.baseline else None
        markdown, result = render(now, ref)
        if args.output:
            for path in (args.report, args.baseline):
                if path and args.output.exists():
                    require(not args.output.samefile(path))
            args.output.write_text(markdown, encoding="utf-8")
        else:
            print(markdown, end="")
        return result
    except (ValueError, TypeError, OverflowError, OSError, RecursionError, ZeroDivisionError):
        print("Erro de leitura ou escrita, formato inválido ou medições incompatíveis. "
              "Compare a mesma origem e cenário, com duração semelhante (±10%), sem perdas "
              "e ao menos 10 janelas válidas no dispositivo.", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
