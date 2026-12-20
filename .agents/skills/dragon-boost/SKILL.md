---
name: dragon-boost
description: "Meça e investigue FPS, memória, uso de energia e desempenho térmico no iPhone 15."
---

# Dragon Boost

Siga [AGENTS.md](../../../AGENTS.md) e [START_HERE.md](../../../START_HERE.md). Trabalhe em português brasileiro, com iPhone 15 como prioridade. Abra somente fontes pertinentes ao escopo autorizado.

## Procedimento

Defina cenário e baseline repetíveis. Registre versão, mundo, perfil, carregamento e gravação quando conhecidos. Meça FPS, tempo por quadro e estabilidade prolongada; isole gargalo de CPU/GPU/memória antes de mudar parâmetros.

## Entrega verificável

Compare condições equivalentes. 60 FPS é meta até ser medido; mantenha qualidade e rollback.

## Performance P1

Na branch `experiment/dragon-performance`, siga [Dragon Performance](../../../docs/DRAGON_PERFORMANCE.md). Use `python3 scripts/dragon_report.py /tmp/atual.json --baseline /tmp/referencia.json` apenas em condições equivalentes. Separe sinais, hipóteses e causa reproduzida. Nunca misture cenários sintéticos e medições físicas. Preserve os arquivos reais fora do Git. Não ajuste parâmetros sem evidência.
