"""Analisa a cadência das chamadas de swap. Uso e códigos de saída em --help."""
import argparse
import json
import math
from pathlib import Path
import re
from statistics import median
import sys

LIMIT = 2 * 1024 * 1024
SOURCES = {"synthetic": "simulação sintética", "device": "dispositivo"}
SCENARIOS = {"gameplay": "partida", "steady": "ritmo constante", "stutter": "pausas"}
THERMAL = ("nominal", "moderado", "sério", "crítico")
COUNTS = ("swaps", "intervals", "dropped", "over50", "over100", "thermal")
TIMES = ("p50_ms", "p95_ms", "p99_ms", "max_ms")
FIELDS = set(COUNTS + TIMES + ("seconds", "memory_mib", "cpu_pct"))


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
    require(isinstance(doc, dict) and doc.keys() == {"schema", "source", "scenario", "revision", "samples"})
    require(type(doc["schema"]) is int and doc["schema"] == 1)
    require(doc["source"] in SOURCES and doc["scenario"] in SCENARIOS)
    require(re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9._-]{0,63}", doc["revision"]))
    samples = doc["samples"]
    require(isinstance(samples, list) and 1 <= len(samples) <= 1800)
    for row in samples:
        require(isinstance(row, dict) and row.keys() == FIELDS)
        for key, value in row.items():
            if key in ("cpu_pct", "memory_mib") and value is None:
                continue
            require(type(value) in (int, float) and math.isfinite(value) and 0 <= value <= 2**53)
            if key in COUNTS:
                require(type(value) is int)
        require(1e-9 <= row["seconds"] <= 86400 and row["thermal"] < len(THERMAL))
        require(row["over100"] <= row["over50"] <= row["intervals"] <= row["swaps"])
        require(row["p50_ms"] <= row["p95_ms"] <= row["p99_ms"] <= row["max_ms"] + 1)
        if not row["intervals"]:
            require(all(row[k] == 0 for k in TIMES))
    return doc


def summarize(doc):
    rows = doc["samples"]
    timed = [r for r in rows if r["intervals"]]
    cpu = [r for r in rows if r["cpu_pct"] is not None]

    def total(field):
        return sum(r[field] for r in rows)

    seconds = total("seconds")
    return dict(
        kind=(doc["source"], doc["scenario"]), count=len(rows), seconds=seconds,
        timed=len(timed), dropped=total("dropped"), thermal=max(r["thermal"] for r in rows),
        rate=total("swaps") / seconds if total("swaps") else None,
        pauses=total("over50") / seconds if timed else None, long=total("over100") if timed else None,
        cpu=sum(r["cpu_pct"] * r["seconds"] for r in cpu) / sum(r["seconds"] for r in cpu) if cpu else None,
        memory=max((r["memory_mib"] for r in rows if r["memory_mib"] is not None), default=None),
        maximum=max(r["max_ms"] for r in timed) if timed else None,
        **{k: median(r[k] for r in timed) if timed else None for k in TIMES[:3]}
    )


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
