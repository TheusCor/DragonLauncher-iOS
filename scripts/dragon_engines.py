"""P6 · Comparação observacional de rotas. Lê apenas relatórios locais."""
import argparse
import hashlib
import json
from pathlib import Path
from statistics import median
import sys

from dragon_report import display, read_report, summarize

# Columns use per-minute rates to account for small differences in elapsed time.
METRICS = ("Swaps/s", "≥ 50 ms/min", "≥ 100 ms/min", "Maior pausa (ms)",
           "p95 mediano (ms)", "Dentro do swap (ms)", "Fora do swap (ms)")


class Inconclusive(Exception):
    pass


def check(ok, reason):
    if not ok:
        raise Inconclusive(reason)


def capture(path, seen):
    doc = read_report(path)
    check(doc.get("renderer", "unknown") != "unknown", "Rota ausente ou desconhecida.")
    check(doc.get("profile") != "abba", "Compare motores com perfil fixo.")
    rows = doc["samples"]
    stats = summarize(doc)
    check(stats["kind"] == ("device", "gameplay"), "Use capturas de partida no dispositivo.")
    check(stats["seconds"] >= 120 and stats["timed"] >= 100, "Captura incompleta. Use dois minutos.")
    check(not stats["dropped"] and stats["coverage"] == 100, "Perdas ou cobertura incompleta.")
    check(stats["thermal"] < 2, "Estado térmico sério ou crítico.")
    check(not any(row.get("events_dropped", 0) for row in rows), "Perda de eventos.")
    # Reformatting or renaming a file does not create an independent observation.
    signature = hashlib.sha256(json.dumps(rows, sort_keys=True).encode()).digest()
    check(signature not in seen, "A mesma série de amostras foi reutilizada.")
    seen.add(signature)
    moderate = sum(r["seconds"] for r in rows if r["thermal"] == 1) / stats["seconds"]
    stats.update(moderate=moderate, start=rows[0]["thermal"], end=rows[-1]["thermal"],
                 revision=doc["revision"], profile=doc.get("profile"))
    stats["values"] = (stats["rate"], stats["pauses"] * 60, stats["long"] * 60 / stats["seconds"],
                       stats["maximum"], stats["p95_ms"], stats["present_ms"], stats["outside_ms"])
    return stats


def compare(paths, equivalent):
    check(equivalent, "Confirme o cenário e a ordem cronológica com --equivalent.")
    check(len(paths) % 4 == 0, "Forneça blocos completos de quatro capturas em ordem A B B A.")
    seen = set()
    runs = [capture(path, seen) for path in paths]
    a, b = (run["renderer"] for run in runs[:2])
    check(a != b, "Selecione duas rotas diferentes.")
    check(all(run["renderer"] == (a, b, b, a)[i % 4] for i, run in enumerate(runs)),
          "As rotas devem seguir a ordem A B B A em cada bloco.")
    check(all((r["revision"], r["profile"]) == (runs[0]["revision"], runs[0]["profile"]) for r in runs),
          "Mantenha a revisão e o perfil. Compare versões separadamente com dragon_report.py.")
    pairs, lines = [], [
        "# Dragon Engine Lab", "",
        f"A = {a} · B = {b}. Diferenças B menos A em cada par, na ordem de coleta.", "",
        "| Captura | Moderado (%) | " + " | ".join(METRICS) + " |",
        "|---|" + "---:|" * (len(METRICS) + 1)]
    for i in range(0, len(runs), 2):
        first, second = runs[i:i+2]
        check(max(first["seconds"], second["seconds"]) <= 1.05 * min(first["seconds"], second["seconds"]),
              "Duração dos pares difere em mais de 5%.")
        check(first["start"] == second["start"] and first["end"] == second["end"] and
              abs(first["moderate"] - second["moderate"]) <= 0.10,
              "Condições térmicas diferentes. Iguale o início, fim e tempo moderado (±10 pontos percentuais).")
        for index, run in enumerate((first, second), i + 1):
            lines.append(f'| {index} · {run["renderer"]} | {display(run["moderate"] * 100)} | ' +
                         " | ".join(map(display, run["values"])) + " |")
        ref, alt = (first, second) if first["renderer"] == a else (second, first)
        delta = [y - x for x, y in zip(ref["values"], alt["values"])]
        pairs.append(delta)
        lines.append("| Δ B − A | — | " + " | ".join(map(display, delta)) + " |")
    lines.append("| Mediana dos Δ | — | " + " | ".join(display(median(col)) for col in zip(*pairs)) + " |")
    lines.extend(["", "Nas pausas, valores negativos favorecem B. A taxa mede pedidos de troca de quadros.",
                  "A ordem e o cenário dependem da confirmação externa. As diferenças são descritivas.",
                  "Não há classificação automática de motores ou medição direta de GPU ou bateria."])
    return "\n".join(lines)


def main():
    parser = argparse.ArgumentParser(description="P6 · Saída 0 comparação descritiva, 1 inconclusiva, 2 erro.")
    parser.add_argument("reports", type=Path, nargs="+", help="JSONs cronológicos em blocos A B B A")
    parser.add_argument("--equivalent", action="store_true", help="Confirmo ordem, mesmo aparelho, jogo, "
                        "mundo, percurso, mods, chunks, energia, perfil e ajustes, exceto pela rota gráfica")
    args = parser.parse_args()
    try:
        print(compare(args.reports, args.equivalent))
        return 0
    except Inconclusive as exc:
        print("Inconclusivo.", exc, file=sys.stderr)
        return 1
    except (ValueError, TypeError, OverflowError, OSError, RecursionError, ZeroDivisionError):
        print("Falha de leitura ou relatório inválido.", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
